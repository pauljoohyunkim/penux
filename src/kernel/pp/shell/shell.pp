constant SHELL_LINE_BUFFER_SIZE :: usize = 256uz;

let shell_line_buffer :: [uint8 : SHELL_LINE_BUFFER_SIZE];
let shell_line_buffer_len :: usize;

func penux_shell_start :: () -> void {
    // Keyboard Press Ring Buffer Consumer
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
            if (ascii != 0uss) {
                kprint_putchar(ascii);
                shell_line_buffer[shell_line_buffer_len] = ascii;
                shell_line_buffer_len += 1uz;
            } else {
                kprint_string("<Unprintable>");
            }
        } else {
            halt_until_interrupt();
        }
    }

}
