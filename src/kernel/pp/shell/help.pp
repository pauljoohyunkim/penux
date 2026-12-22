
func penux_shell_help :: () -> void {
    kprint_string("Available commands:\n");
    kprint_string("clear: Clears the screen\n");
    kprint_string("echo: A typical \"echo\" program. Repeats the given arguments\n");
    kprint_string("heap: Prints info about heap usage\n");
    kprint_string("help: Shows this help menu\n");
    kprint_string("module: Shows loaded module info\n");
}
