
func kernel_main :: () -> void {
    encodeGdtEntry(@gdt_table[8uz], GDT {
        .base = 0u,
        .limit = 0xFFFFFu,
        .access_byte = 0x9Auss,
        .flags = 0xCuss
    });
    encodeGdtEntry(@gdt_table[16uz], GDT {
        .base = 0u,
        .limit = 0xFFFFFu,
        .access_byte = 0x92uss,
        .flags = 0xCuss
    });

    terminal_initialize();

    let hello_world :: [uint8 : 12u] = @"Hello World";

    // The array literal is NUL-terminated, so the length without the terminator is `#hello_world - 1uz`.
    terminal_write(@hello_world[0uz] as ptr[const uint8], #hello_world - 1uz);


}
