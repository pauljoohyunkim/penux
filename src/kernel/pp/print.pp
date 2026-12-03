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
