
func shell_dispatch :: () -> void {
    let idx :: usize = 0uz;

    // Skip white spaces
    while (idx < shell_line_buffer_len) {
        if (isspace(shell_line_buffer[idx] as int32) == 0) {
            break;
        }
        idx += 1uz;
    }

    // Now idx is at first non-whitespace (or end)
    let command_start_idx :: const usize = idx;
    while (idx < shell_line_buffer_len) {
        if (isspace(shell_line_buffer[idx] as int32) > 0) {
            break;
        }
        idx += 1uz;
    }
    let command_length :: const usize = idx - command_start_idx;

    if (command_length > 0uz) {
        kprint_write(@shell_line_buffer[command_start_idx] as ptr[const uint8], command_length);
        kprint_putchar('\n');
    }
}
