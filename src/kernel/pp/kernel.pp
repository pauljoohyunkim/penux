// From multiboot.h
constant MULTIBOOT_BOOTLOADER_MAGIC :: uint32 = 0x2BADB002u;

// Lowest physical address the heap may use. Everything below 1 MiB is low
// memory holding the IVT/BDA/EBDA, the VGA/BIOS holes, and bootloader data
// (multiboot info and the memory map buffer).
constant LOW_MEMORY_LIMIT :: uint32 = 0x100000u;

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

    // Hello World
    let hello_world :: [uint8 : 13u] = @"Hello World\n";
    terminal_write_cstr(@hello_world[0uz] as ptr[const uint8]);

    // Memory Detection
    {
        // Verifies memory magic number
        if (mb_magic == MULTIBOOT_BOOTLOADER_MAGIC) {
            let boot_magic_good :: const [uint8 : 37u] = @"[+] Multiboot Bootloader Magic Good\n";
            terminal_write_cstr(@boot_magic_good[0uz] as ptr[const uint8]);
        } else {
            let boot_magic_bad :: const [uint8 : 36u] = @"[-] Multiboot Bootloader Magic Bad ";
            terminal_write_cstr(@boot_magic_bad[0uz] as ptr[const uint8]);
            terminal_write_uint32_hex(mb_magic);
            terminal_putchar('\n');
        }

        // Flag check
        // https://www.gnu.org/software/grub/manual/multiboot/html_node/Boot-information-format.html#Boot%20information%20format
        // If bit 6 in the flags uint16_t is set, then the mmap_* fields are valid, and indicate the address and length of a buffer containing a memory map of the machine provided by the BIOS. mmap_addr is the address, and mmap_length is the total size of the buffer. The buffer consists of one or more of the following size/structure pairs (size is really used for skipping to the next pair):
        let mb_info :: mb_info_t = $(mb_info_addr as ptr[mb_info_t]);
        if (mb_info.flags >> 6u & 1u == 0u) {
            let mb_flag_error :: const [uint8 : 35u] = @"[-] Multiboot Bootloader Flag Bad\n";
            terminal_write_cstr(@mb_flag_error[0uz] as ptr[const uint8]);
        } else {
            let mb_flag_good :: const [uint8 : 36u] = @"[+] Multiboot Bootloader Flag Good\n";
            terminal_write_cstr(@mb_flag_good[0uz] as ptr[const uint8]);
        }

        let cursor :: uint32 = mb_info.mmap_addr;
        let kernel_end_addr :: uint32 = @kernel_end as uint32;

        // One byte past the end of the mmap array. It also doubles as the
        // lower bound below so the heap never overlaps the still-in-use table
        // we are iterating over.
        let mmap_end :: uint32 = mb_info.mmap_addr + mb_info.mmap_length;

        // Largest contiguous `type == 1` region usable as the initial bump heap.
        let best_start :: uint32 = 0u;
        let best_end :: uint32 = 0u;

        while (cursor < mmap_end) {
            let mmmt :: mmap_t = $(cursor as ptr[mmap_t]);
            let info_text :: const [uint8 : 38u] = @"Start Address | Length | Size | Type\n";
            terminal_write_cstr(@info_text[0uz]);
            terminal_write_uint32_hex(mmmt.base_addr_high);
            terminal_write_uint32_hex(mmmt.base_addr_low);
            terminal_putchar(' ');
            terminal_write_uint32_hex(mmmt.length_high);
            terminal_write_uint32_hex(mmmt.length_low);
            terminal_putchar(' ');
            terminal_write_uint32_hex(mmmt.size);
            terminal_putchar(' ');
            terminal_write_uint32_hex(mmmt.type);
            if (mmmt.type == MULTIBOOT_MEMORY_AVAILABLE) {
                terminal_putchar(' ');
                terminal_putchar('A');

                // A single `type == 1` entry is contiguous, so it cannot itself
                // contain reserved/MMIO holes; we only need to trim its ends.
                // 1. Fit in 32 bits.
                if (mmmt.base_addr_high == 0u && mmmt.length_high == 0u) {
                    let base :: uint32 = mmmt.base_addr_low;
                    let len :: uint32 = mmmt.length_low;

                    // 2. Non-empty and `base + len` does not overflow 32 bits.
                    if (len > 0u && len <= 0xFFFFFFFFu - base) {
                        let start_addr :: uint32 = base;
                        let region_end :: uint32 = base + len;

                        // 3. Never hand out low memory (IVT/BDA/EBDA and the
                        //    multiboot info/mmap buffer live below 1 MiB).
                        if (start_addr < LOW_MEMORY_LIMIT) {
                            start_addr = LOW_MEMORY_LIMIT;
                        }

                        // 4. Never hand out the kernel image or its stack
                        //    (`kernel_end` is after `.bss`, which contains the stack).
                        if (start_addr < kernel_end_addr) {
                            start_addr = kernel_end_addr;
                        }

                        // 5. Do not overwrite the still-in-use mmap buffer.
                        if (start_addr < mmap_end) {
                            start_addr = mmap_end;
                        }

                        // 6. Do not overwrite loaded modules (e.g. the ramdisk
                        //    image) or the module array itself. The multiboot
                        //    module list is only valid when bit 3 of `flags` is
                        //    set and at least one module is present.
                        if ((mb_info.flags >> 3u) & 1u != 0u && mb_info.mods_count > 0u) {
                            let mods_bytes :: uint32 = mb_info.mods_count * (sizeof(mb_module_t) as uint32);
                            let mods_end :: uint32 = mb_info.mods_addr + mods_bytes;
                            if (start_addr < mods_end) {
                                start_addr = mods_end;
                            }

                            let mod_cursor :: uint32 = mb_info.mods_addr;
                            let mods_array_end :: uint32 = mb_info.mods_addr + mods_bytes;
                            while (mod_cursor < mods_array_end) {
                                let module :: mb_module_t = $(mod_cursor as ptr[mb_module_t]);
                                let mod_start :: uint32 = module.mod_start;
                                let mod_end :: uint32 = module.mod_end;

                                // Advance start_addr past this module range.
                                if (mod_start <= start_addr && start_addr < mod_end) {
                                    start_addr = mod_end;
                                }

                                mod_cursor += (sizeof(mb_module_t) as uint32);
                            }
                        }

                        // Keep the biggest non-empty remainder as the heap.
                        if (start_addr < region_end && (region_end - start_addr) > (best_end - best_start)) {
                            best_start = start_addr;
                            best_end = region_end;
                        }
                    }
                }
            }
            terminal_putchar('\n');

            // This should not happen, but to guard against infinite loop
            if (mmmt.size == 0u) {
                let error_text :: const [uint8 : 19u] = @"[-] mmmt.size = 0\n";
                terminal_write_cstr(@error_text[0uz]);
                break;
            }

            cursor += mmmt.size + 4u;
        }

        // Align best_start to HEAP_ALIGN. Reject the region if rounding up
        // would overflow or run past the end we found.
        {
            let rem :: uint32 = best_start % (HEAP_ALIGN as uint32);
            if (rem != 0u) {
                let pad :: uint32 = (HEAP_ALIGN as uint32) - rem;
                if (best_start <= 0xFFFFFFFFu - pad) {
                    let aligned :: uint32 = best_start + pad;
                    if (aligned < best_end) {
                        best_start = aligned;
                    } else {
                        best_start = 0u;
                    }
                } else {
                    best_start = 0u;
                }
            }
        }

        if (best_start != 0u) {
            let heap_text :: const [uint8 : 24u] = @"[+] Heap region chosen\n";
            terminal_write_cstr(@heap_text[0uz]);
            terminal_write_uint32_hex(best_start);
            terminal_putchar(' ');
            terminal_write_uint32_hex(best_end);
            terminal_putchar('\n');

            set_heap_start_end(best_start as ptr[void], best_end as ptr[void]);
        } else {
            let heap_error :: const [uint8 : 33u] = @"[-] No usable heap region found\n";
            terminal_write_cstr(@heap_error[0uz]);
        }
    }

    // String/List can be used now, but scope-guard it.

    // Loading module infos
    {
        let mb_info :: mb_info_t = $(mb_info_addr as ptr[mb_info_t]);
        if ((mb_info.flags >> 3u) & 1u != 0u && mb_info.mods_count > 0u) {
            let mod_cursor :: uint32 = mb_info.mods_addr;
            let mods_array_end :: uint32 = mb_info.mods_addr + mb_info.mods_count * (sizeof(mb_module_t) as uint32);
            while (mod_cursor < mods_array_end) {
                let module :: mb_module_t = $(mod_cursor as ptr[mb_module_t]);
                let mod_start :: ptr[uint8] = module.mod_start as ptr[uint8];
                let mod_size :: usize = (module.mod_end - module.mod_start) as usize;
                let mod_name :: ptr[const uint8] = module.cmdline as ptr[const uint8];
                list_push(module_infos, penux_module_info_t {
                    .mod_start = mod_start,
                    .mod_size = mod_size,
                    .mod_name = mod_name
                });

                // Report the loaded module (text mode, pre-13h).
                {
                    let mod_loaded_msg :: const [uint8 : 20u] = @"[+] Module loaded: ";
                    terminal_write_cstr(@mod_loaded_msg[0uz] as ptr[const uint8]);
                }
                terminal_write_cstr(mod_name);
                {
                    let mod_at_msg :: const [uint8 : 4u] = @" @ ";
                    terminal_write_cstr(@mod_at_msg[0uz] as ptr[const uint8]);
                }
                terminal_write_uint32_hex(mod_start as uint32);
                {
                    let mod_size_msg :: const [uint8 : 7u] = @" size ";
                    terminal_write_cstr(@mod_size_msg[0uz] as ptr[const uint8]);
                }
                terminal_write_uint32(mod_size as uint32);
                {
                    let mod_bytes_msg :: const [uint8 : 8u] = @" bytes\n";
                    terminal_write_cstr(@mod_bytes_msg[0uz] as ptr[const uint8]);
                }
                mod_cursor += (sizeof(mb_module_t) as uint32);
            }
        }
    }

    // Set up 0x13 VGA mode for graphics mode
    if (!vga_is_m13) {
        vga_setup_mode13();
    }
    vga_fill_screen(VGA_Color::WHITE as uint8);
    {
        kprint_setcolor(VGA_Color::BLACK as uint8);
        kprint_string("Welcome to Penux!\n");
    }

    penux_shell_start();
}
