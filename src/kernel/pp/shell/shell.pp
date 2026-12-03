let shell_line_buffer :: [uint8 : SHELL_LINE_BUFFER_SIZE];
let shell_line_buffer_len :: usize;

let shell_PS1 :: [uint8 : 16u] = [uint8 : 16u; 's', 'h', 'e', 'l', 'l', '>', ' ' ];

func penux_shell_start :: () -> void {
    // Keyboard Press Ring Buffer Consumer
    kprint_cstr(@shell_PS1[0uz] as ptr[const uint8]);
    while (true) {
        if (keyboard_ring_buffer_read_idx != keyboard_ring_buffer_write_idx) {
            // Read
            let scancode :: uint8 = keyboard_ring_buffer[keyboard_ring_buffer_read_idx];
            keyboard_ring_buffer_read_idx += 1uz;
            keyboard_ring_buffer_read_idx %= #keyboard_ring_buffer;

            let is_release :: bool = scancode_is_released(scancode);
            {

                let basecode :: uint8 = scancode & SCANCODE_BASECODE_FILTER;
                // Shiftedness
                if (basecode == KeyBaseCode::LSHIFT as uint8 || basecode == KeyBaseCode::RSHIFT as uint8) {
                    shifted = !is_release;
                    continue;
                }
                if (basecode == KeyBaseCode::LCTRL as uint8) {
                    lctrled = !is_release;
                    continue;
                }
                // Backspace
                if (basecode == KeyBaseCode::BACKSPACE as uint8 && !is_release) {
                    if (shell_line_buffer_len > 0uz) {
                        kprint_remove_last();
                        shell_line_buffer_len -= 1uz;
                        shell_line_buffer[shell_line_buffer_len] = 0uss;
                    }
                    continue;
                }
            }
            if (is_release) {
                continue;
            }

            let ascii :: uint8 = scancode_to_ascii(scancode);
            if (ascii == '\n') {
                kprint_putchar('\n');

                // Dispatch: Reads shell_line_buffer and acts on it.
                shell_dispatch();
                kprint_cstr(@shell_PS1[0uz] as ptr[const uint8]);

                // Empty the line buffer
                shell_line_buffer_len = 0uz;
                memset(@shell_line_buffer[0uz] as ptr[void], '\0' as int32, #shell_line_buffer);
            } else if (lctrled && ascii == 'c') {
                let original_shell_line_buffer_len :: usize = shell_line_buffer_len;
                for (let i :: usize = 0uz; i < original_shell_line_buffer_len; i += 1uz) {
                    kprint_remove_last();
                    shell_line_buffer_len -= 1uz;
                    shell_line_buffer[shell_line_buffer_len] = 0uss;
                }
            } else if (ascii != 0uss) {
                // Buffer guard
                if (shell_line_buffer_len < SHELL_LINE_MAX_CHAR) {
                    kprint_putchar(ascii);
                    shell_line_buffer[shell_line_buffer_len] = ascii;
                    shell_line_buffer_len += 1uz;
                }
            }
        } else {
            halt_until_interrupt();
        }
    }

}
