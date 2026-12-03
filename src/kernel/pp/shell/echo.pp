
func penux_shell_echo :: (argv :: [ptr[uint8]]) -> void {
    let argc :: usize = #argv;
    for (let i :: usize = 1uz; i < argc; i += 1uz) {
        kprint_cstr(argv[i] as ptr[const uint8]);
        kprint_putchar(' ');
    }
    kprint_putchar('\n');
}
