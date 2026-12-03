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
