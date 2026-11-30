// From multiboot.h
constant MULTIBOOT_BOOTLOADER_MAGIC :: uint32 = 0x2BADB002u;

func kernel_main :: (mb_magic :: uint32, mb_info_addr :: uint32) -> void {
    // Set up GDT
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
    // Fill GDT_PTR
    // limit = 24-byte gdb_table - 1
    gdt_ptr[0uz] = #gdt_table as uint8 - 1uss;
    gdt_ptr[1uz] = 0uss;
    {
        let base_addr :: uint32 = @gdt_table[0uz] as uint32;
        gdt_ptr[2uz] = (base_addr & 0xFFu) as uint8;
        gdt_ptr[3uz] = ((base_addr >> 8u) & 0xFFu) as uint8;
        gdt_ptr[4uz] = ((base_addr >> 16u) & 0xFFu) as uint8;
        gdt_ptr[5uz] = ((base_addr >> 24u) & 0xFFu) as uint8;
    }
    gdt_flush(@gdt_ptr[0uz]);

    // Setup IDT
    pic_remap();
    fillIdtEntry(isr_kbd_stub_addr, 0x21uz);
    idtr_val.limit = (#idt * 8uz - 1uz) as uint16;
    idtr_val.base = @idt[0uz] as uint32;
    idt_load(@idtr_val);
    enable_interrupts();






    // TTY Output
    terminal_initialize();

    let hello_world :: [uint8 : 12u] = @"Hello World";

    // The array literal is NUL-terminated, so the length without the terminator is `#hello_world - 1uz`.
    terminal_write(@hello_world[0uz] as ptr[const uint8], #hello_world - 1uz);

    {
        // Verifies memory magic number
        let memory_map_text :: [uint8 : 8u] = @"MemGood";
        if (mb_magic == MULTIBOOT_BOOTLOADER_MAGIC) {
            terminal_write_cstr(@memory_map_text[0uz] as ptr[const uint8]);
        }

        // Flag check
        let mb_info :: mb_info_addr = $(mb_info_addr as ptr[mb_info_addr]);
        if (mb_info.flags >> 6u & 1u == 0u) {
            let error_text :: [uint8 : 6u] = @"ERROR";
            terminal_write_cstr(@error_text[0uz] as ptr[const uint8]);
        }
    }

    // Keyboard Press Ring Buffer Consumer
    while (true) {
        if (keyboard_ring_buffer_read_idx != keyboard_ring_buffer_write_idx) {
            // Read
            let scancode :: uint8 = keyboard_ring_buffer[keyboard_ring_buffer_read_idx];
            keyboard_ring_buffer_read_idx += 1uz;
            keyboard_ring_buffer_read_idx %= #keyboard_ring_buffer;

            let is_release :: bool = scancode_is_released(scancode);
            // Shiftedness
            {
                let basecode :: uint8 = scancode & SCANCODE_BASECODE_FILTER;
                if (basecode == KeyBaseCode::LSHIFT as uint8 || basecode == KeyBaseCode::RSHIFT as uint8) {
                    shifted = !is_release;
                    continue;
                }
            }

            if (is_release) {
                let text :: [uint8 : 5u] = @"Rls ";
                terminal_write(@text[0uz] as ptr[const uint8], #text-1uz);
            }
            let ascii :: uint8 = scancode_to_ascii(scancode);
            if (ascii != 0uss) {
                terminal_write(@ascii as ptr[const uint8], 1uz);
            } else {
                let text :: [uint8 : 14u] = @"<Unprintable>";
                terminal_write_cstr(@text[0uz] as ptr[const uint8]);
            }
        } else {
            halt_until_interrupt();
        }
    }
}
