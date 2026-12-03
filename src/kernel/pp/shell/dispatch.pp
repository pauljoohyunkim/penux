
let shell_line_dispatch_buffer :: [uint8 : SHELL_LINE_BUFFER_SIZE];

func shell_match_command :: (command_start_idx :: usize, command_length :: usize, expected_command :: const string&) -> bool {
    if (command_length != #expected_command) {
        return false;
    }

    for (let i :: usize = 0uz; i < command_length; i += 1uz) {
        if (shell_line_dispatch_buffer[i] != expected_command[i]) {
            return false;
        }
    }

    return true;
}

func shell_dispatch :: () -> void {
    let idx :: usize = 0uz;

    // Clear buffer from last time.
    memset(@shell_line_dispatch_buffer[0uz] as ptr[void], 0, SHELL_LINE_BUFFER_SIZE);

    // Copy buffer
    memcpy(@shell_line_dispatch_buffer[0uz] as ptr[void], @shell_line_buffer[0uz] as ptr[const void], SHELL_LINE_BUFFER_SIZE);

    // Skip white spaces
    while (idx < shell_line_buffer_len) {
        if (isspace(shell_line_dispatch_buffer[idx] as int32) == 0) {
            break;
        }
        idx += 1uz;
    }

    // Now idx is at first non-whitespace (or end)
    let command_start_idx :: const usize = idx;
    while (idx < shell_line_buffer_len) {
        if (isspace(shell_line_dispatch_buffer[idx] as int32) > 0) {
            break;
        }
        idx += 1uz;
    }
    let command_length :: const usize = idx - command_start_idx;

    if (command_length > 0uz) {
        //kprint_write(@shell_line_buffer[command_start_idx] as ptr[const uint8], command_length);
        //kprint_putchar('\n');
        // Check if available command
        if (shell_match_command(command_start_idx, command_length, "echo")) {
            kprint_string("Echo detected.\n");
        } else {
            kprint_string("Unknown command: ");
            kprint_write(@shell_line_dispatch_buffer[command_start_idx] as ptr[const uint8], command_length);
            kprint_putchar('\n');
        }
    }
}
