
let shell_line_dispatch_buffer :: [uint8 : SHELL_LINE_BUFFER_SIZE];

func shell_match_command :: (command_start :: ptr[const uint8], expected_command :: const string&) -> bool {
    let command_length :: const usize = strlen(command_start);
    if (command_length != #expected_command) {
        return false;
    }

    for (let i :: usize = 0uz; i < command_length; i += 1uz) {
        if (command_start[i] != expected_command[i]) {
            return false;
        }
    }

    return true;
}

func shell_dispatch :: () -> void {
    let idx :: usize = 0uz;
    let argv :: [ptr[uint8]] = [ptr[uint8];];

    // Clear buffer from last time.
    memset(@shell_line_dispatch_buffer[0uz] as ptr[void], 0, SHELL_LINE_BUFFER_SIZE);

    // Copy buffer
    memcpy(@shell_line_dispatch_buffer[0uz] as ptr[void], @shell_line_buffer[0uz] as ptr[const void], SHELL_LINE_BUFFER_SIZE);

    // Tokenize the dispatch buffer in place: every whitespace-delimited token
    // gets its trailing whitespace overwritten with '\0', and a pointer to its
    // first byte is pushed onto argv. `shell_line_buffer_len` is at most
    // SHELL_LINE_MAX_CHAR (SIZE - 1), so writing the terminator at `idx` (which
    // is <= shell_line_buffer_len) always stays inside the buffer.
    while (idx < shell_line_buffer_len) {
        // Skip leading whitespace.
        while (idx < shell_line_buffer_len && isspace(shell_line_dispatch_buffer[idx] as int32) > 0) {
            idx += 1uz;
        }
        if (idx >= shell_line_buffer_len) {
            break;
        }

        // Start of a token.
        let token_start_idx :: const usize = idx;
        while (idx < shell_line_buffer_len && isspace(shell_line_dispatch_buffer[idx] as int32) == 0) {
            idx += 1uz;
        }

        // Terminate the token (idx is at whitespace or end-of-buffer, both < SIZE).
        shell_line_dispatch_buffer[idx] = 0uss;
        list_push(argv, @shell_line_dispatch_buffer[token_start_idx] as ptr[uint8]);

        idx += 1uz;
    }

    if (#argv > 0uz) {
        let command :: ptr[const uint8] = argv[0uz] as ptr[const uint8];
        let command_length :: usize = strlen(command);
        //for (let i :: usize; i < #argv; i += 1uz) {
        //    kprint_cstr(argv[i] as ptr[const uint8]);
        //    kprint_putchar('\n');
        //}

        // Check if available command
        if (shell_match_command(command, "echo")) {
            penux_shell_echo(argv);
        } else if (shell_match_command(command, "clear")) {
            penux_shell_clear();
        } else if (shell_match_command(command, "heap")) {
            penux_shell_heap();
        } else if (shell_match_command(command, "help")) {
            penux_shell_help();
        } else if (shell_match_command(command, "module")) {
            penux_shell_module();
        } else {
            // Print in red for errors.
            let prev_color :: uint8 = kprint_getcolor();
            kprint_setcolor(VGA_Color::RED as uint8);
            kprint_string("Unknown command: ");
            kprint_write(command as ptr[const uint8], command_length);
            kprint_setcolor(prev_color);
            kprint_putchar('\n');
        }
    }
}
