let shell_line_buffer :: [uint8 : SHELL_LINE_BUFFER_SIZE];
let shell_line_buffer_len :: usize;
let shell_line_buffer_pos :: usize;

// Number of screen columns the prompt occupies ("shell> "). The input area, and
// thus the cursor column, is SHELL_PROMPT_LEN + shell_line_buffer_pos.
constant SHELL_PROMPT_LEN :: usize = 7uz;

// Length of the line currently drawn on screen, so a redraw can wipe the tail of
// a previously longer line.
let shell_drawn_len :: usize;

// Screen row where the prompt (and thus the input area) begins. Fixed while a
// line is being edited; the logical cell `SHELL_PROMPT_LEN + pos` maps to
// `shell_base_row + cell / width` (row) and `cell % width` (column).
let shell_base_row :: usize;

let shell_PS1 :: [uint8 : 16u] = [uint8 : 16u; 's', 'h', 'e', 'l', 'l', '>', ' ' ];

// Rewrites the whole (possibly wrapped) input area: blanks the previous cells,
// redraws the prompt + buffer, then parks the underscore at the logical position.
func shell_redraw :: () -> void {
    let width :: usize = kprint_getwidth();

    // Disable the cursor so the bulk blank/write below does not scatter extra
    // underscores at each advancing head; it is re-enabled once positioned.
    kprint_setcursor(false);

    // Blank the previously drawn cells (prompt + old contents).
    kprint_setcursorpos(shell_base_row, 0uz);
    for (let i :: usize = 0uz; i < SHELL_PROMPT_LEN + shell_drawn_len; i += 1uz) {
        kprint_putchar(' ');
    }

    // Draw prompt + current buffer from the base row.
    kprint_setcursorpos(shell_base_row, 0uz);
    kprint_cstr(@shell_PS1[0uz] as ptr[const uint8]);
    kprint_write(@shell_line_buffer[0uz] as ptr[const uint8], shell_line_buffer_len);
    shell_drawn_len = shell_line_buffer_len;

    // Place the cursor at the wrapped logical position, then show it.
    let cell :: usize = SHELL_PROMPT_LEN + shell_line_buffer_pos;
    kprint_setcursorpos(shell_base_row + cell / width, cell % width);
    kprint_setcursor(true);
}

// Repositions the underscore to the logical cursor cell without touching the
// rest of the line (no blanking, no redraw) — used by the arrow keys.
func shell_move_cursor :: () -> void {
    let width :: usize = kprint_getwidth();
    let cell :: usize = SHELL_PROMPT_LEN + shell_line_buffer_pos;
    kprint_setcursorpos(shell_base_row + cell / width, cell % width);
}

// Restores the real glyph on the cell the cursor currently covers (the cell that
// shows '_'), so it reappears once the cursor moves away.
func shell_restore_cursor_cell :: () -> void {
    let width :: usize = kprint_getwidth();
    let cell :: usize = SHELL_PROMPT_LEN + shell_line_buffer_pos;
    let row :: usize = shell_base_row + cell / width;
    let col :: usize = cell % width;
    // At end-of-line the cursor sits on a blank cell (buffer holds NUL there).
    let ch :: uint8 = shell_line_buffer[shell_line_buffer_pos];
    if (shell_line_buffer_pos >= shell_line_buffer_len) {
        kprint_putcell(row, col, ' ');
    } else {
        kprint_putcell(row, col, ch);
    }
}

func penux_shell_start :: () -> void {
    // Keyboard Press Ring Buffer Consumer
    kprint_setcursor(true);
    kprint_cstr(@shell_PS1[0uz] as ptr[const uint8]);
    shell_base_row = kprint_getrow();

    // Tracks an 0xE0 extended-scancode prefix across ring-buffer reads.
    let extended :: bool = false;

    while (true) {
        if (keyboard_ring_buffer_read_idx != keyboard_ring_buffer_write_idx) {
            // Read
            let scancode :: uint8 = keyboard_ring_buffer[keyboard_ring_buffer_read_idx];
            keyboard_ring_buffer_read_idx += 1uz;
            keyboard_ring_buffer_read_idx %= #keyboard_ring_buffer;

            // Extended-key prefix: the actual code arrives on the next read.
            if (scancode == 0xE0uss) {
                extended = true;
                continue;
            }

            let is_release :: bool = scancode_is_released(scancode);
            {

                let basecode :: uint8 = scancode & SCANCODE_BASECODE_FILTER;

                // Extended (arrow) keys: consume and act on press only.
                if (extended) {
                    extended = false;
                    if (!is_release) {
                        if (basecode == ExtendedKeyBaseCode::LEFT as uint8) {
                            if (shell_line_buffer_pos > 0uz) {
                                shell_restore_cursor_cell();
                                shell_line_buffer_pos -= 1uz;
                                shell_move_cursor();
                            }
                        } else if (basecode == ExtendedKeyBaseCode::RIGHT as uint8) {
                            if (shell_line_buffer_pos < shell_line_buffer_len) {
                                shell_restore_cursor_cell();
                                shell_line_buffer_pos += 1uz;
                                shell_move_cursor();
                            }
                        }
                    }
                    continue;
                }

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
                    if (shell_line_buffer_pos > 0uz) {
                        if (shell_line_buffer_pos == shell_line_buffer_len) {
                            // Deleting at the end: just erase the last cell on screen.
                            shell_line_buffer_len -= 1uz;
                            shell_line_buffer_pos -= 1uz;
                            shell_line_buffer[shell_line_buffer_len] = 0uss;
                            shell_drawn_len = shell_line_buffer_len;
                            kprint_remove_last();
                        } else {
                            // Mid-line delete: shift the tail left and redraw.
                            for (let i :: usize = shell_line_buffer_pos - 1uz; i < shell_line_buffer_len; i += 1uz) {
                                shell_line_buffer[i] = shell_line_buffer[i + 1uz];
                            }
                            shell_line_buffer_len -= 1uz;
                            shell_line_buffer_pos -= 1uz;
                            shell_line_buffer[shell_line_buffer_len] = 0uss;
                            shell_redraw();
                        }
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
                shell_base_row = kprint_getrow();

                // Empty the line buffer
                shell_line_buffer_len = 0uz;
                shell_line_buffer_pos = 0uz;
                shell_drawn_len = 0uz;
                memset(@shell_line_buffer[0uz] as ptr[void], '\0' as int32, #shell_line_buffer);
            } else if (lctrled && ascii == 'c') {
                let original_shell_line_buffer_len :: usize = shell_line_buffer_len;
                for (let i :: usize = 0uz; i < original_shell_line_buffer_len; i += 1uz) {
                    kprint_remove_last();
                    shell_line_buffer_len -= 1uz;
                    shell_line_buffer[shell_line_buffer_len] = 0uss;
                }
                shell_line_buffer_pos = 0uz;
                shell_drawn_len = 0uz;
            } else if (ascii != 0uss) {
                // Buffer guard
                if (shell_line_buffer_len < SHELL_LINE_MAX_CHAR) {
                    if (shell_line_buffer_pos == shell_line_buffer_len) {
                        // Appending at the end: the cursor is already there, so just
                        // emit the glyph (single update) — no blank-and-redraw flicker.
                        shell_line_buffer[shell_line_buffer_len] = ascii;
                        shell_line_buffer_len += 1uz;
                        shell_line_buffer_pos += 1uz;
                        shell_drawn_len = shell_line_buffer_len;
                        kprint_putchar(ascii);
                    } else {
                        // Mid-line insert: shift the tail right and redraw.
                        for (let i :: usize = shell_line_buffer_len; i > shell_line_buffer_pos; i -= 1uz) {
                            shell_line_buffer[i] = shell_line_buffer[i - 1uz];
                        }
                        shell_line_buffer[shell_line_buffer_pos] = ascii;
                        shell_line_buffer_len += 1uz;
                        shell_line_buffer_pos += 1uz;
                        shell_redraw();
                    }
                }
            }
        } else {
            halt_until_interrupt();
        }
    }

}