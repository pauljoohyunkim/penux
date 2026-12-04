func kprint_cstr :: (data :: ptr[const uint8]) -> void {
    if (vga_is_m13) {
        vga_terminal_write_cstr(data);
        vga_update();
    } else {
        terminal_write_cstr(data);
    }
}

func kprint_putchar :: (c :: uint8) -> void {
    if (vga_is_m13) {
        vga_terminal_putchar(c);
        vga_update();
    } else {
        terminal_putchar(c);
    }
}

func kprint_remove_last :: () -> void {
    if (vga_is_m13) {
        vga_terminal_remove_last();
        vga_update();
    } else {
        terminal_remove_last();
    }
}

func kprint_setcolor :: (color :: uint8) -> void {
    if (vga_is_m13) {
        vga_terminal_setcolor(color);
    } else {
        terminal_setcolor(color);
    }
}

func kprint_getcolor :: () -> uint8 {
    if (vga_is_m13) {
        return vga_terminal_getcolor();
    } else {
        return terminal_getcolor();
    }
}

func kprint_setcursor :: (enabled :: bool) -> void {
    if (vga_is_m13) {
        vga_terminal_setcursor(enabled);
    } else {
        terminal_setcursor(enabled);
    }
}

func kprint_setcursorpos :: (row :: usize, col :: usize) -> void {
    if (vga_is_m13) {
        vga_terminal_setcursorpos(row, col);
        vga_update();
    } else {
        terminal_setcursorpos(row, col);
    }
}

func kprint_putcell :: (row :: usize, col :: usize, ch :: uint8) -> void {
    if (vga_is_m13) {
        vga_terminal_putcell(row, col, ch);
        vga_update();
    } else {
        terminal_putcell(row, col, ch);
    }
}

func kprint_getwidth :: () -> usize {
    if (vga_is_m13) {
        return vga_terminal_getwidth();
    } else {
        return terminal_getwidth();
    }
}

func kprint_getrow :: () -> usize {
    if (vga_is_m13) {
        return vga_terminal_getrow();
    } else {
        return terminal_getrow();
    }
}

func kprint_clear :: () -> void {
    if (vga_is_m13) {
        vga_terminal_clear();
        vga_update();
    } else {
        terminal_clear();
    }
}

func kprint_string :: (data :: const string&) -> void {
    if (vga_is_m13) {
        vga_terminal_write_string(data);
        vga_update();
    } else {
        terminal_write_string(data);
    }
}

func kprint_write :: (data :: ptr[const uint8], size :: usize) -> void {
    if (vga_is_m13) {
        vga_terminal_write(data, size);
        vga_update();
    } else {
        terminal_write(data, size);
    }
}

func kprint_write_int :: (value :: int32, radix :: int32) -> void {
    let buffer :: [uint8 : 16u];
    itoa(value, @buffer[0uz] as ptr[uint8], radix);
    kprint_write(@buffer[0uz] as ptr[const uint8], strlen(@buffer[0uz] as ptr[const uint8]));
}

func kprint_write_uint :: (value :: uint32, radix :: int32) -> void {
    let buffer :: [uint8 : 16u];
    utoa(value, @buffer[0uz] as ptr[uint8], radix);
    kprint_write(@buffer[0uz] as ptr[const uint8], strlen(@buffer[0uz] as ptr[const uint8]));
}

// Prints a pointer as 0x-prefixed, full-width (8 hex digits) uppercase, e.g.
// "0x00B8000". Pointer width is 32-bit on this target.
func kprint_pointer :: (p :: ptr[const void]) -> void {
    let buffer :: [uint8 : 11u];
    buffer[0uz] = '0';
    buffer[1uz] = 'x';

    let value :: uint32 = p as uint32;
    for (let i :: uint32 = 0u; i < 8u; i += 1u) {
        let shift :: uint32 = (7u - i) * 4u;
        let nibble :: uint32 = (value >> shift) & 0xFu;
        let digit :: uint8;
        if (nibble < 10u) {
            digit = '0' + (nibble as uint8);
        } else {
            digit = 'A' + ((nibble - 10u) as uint8);
        }
        buffer[2uz + i as usize] = digit;
    }
    buffer[10uz] = 0uss;

    kprint_write(@buffer[0uz] as ptr[const uint8], 10uz);
}
