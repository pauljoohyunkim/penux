lambda vga_entry_color :: (fg :: uint8, bg :: uint8) -> uint8 {
    return (fg as uint8) | (bg as uint8 << 4uss);
}

lambda vga_entry :: (ch :: uint8, color :: uint8) -> uint16 {
    return (ch as uint16) | (color as uint16 << 8us);
}

// Screen geometry is a pointer-width quantity: it indexes the VGA buffer with `usize`.
constant VGA_WIDTH :: usize = 80uz;
constant VGA_HEIGHT :: usize = 25uz;
constant VGA_MEMORY :: usize = 0xB8000uz;

// The VGA text buffer is a plain `ptr[uint16]`: subscripting derives the byte offset by scaling with
// the element size, so a 64-bit build cannot truncate the address.
// The VGA text buffer is memory-mapped hardware, so it is a `ptr[volatile uint16]` to force
// every cell access to be a real load/store that the compiler cannot elide or reorder.
let terminal_buffer :: ptr[volatile uint16] = VGA_MEMORY as ptr[volatile uint16];

let terminal_row :: usize;
let terminal_column :: usize;
let terminal_color :: uint8;
let terminal_cursor_enabled :: bool = false;

func terminal_initialize :: () -> void {
    terminal_row = 0uz;
    terminal_column = 0uz;
    terminal_color = vga_entry_color(VGA_Color::LIGHT_GRAY as uint8, VGA_Color::BLACK as uint8);

    for (let y :: usize = 0uz; y < VGA_HEIGHT; y += 1uz) {
        for (let x :: usize = 0uz; x < VGA_WIDTH; x += 1uz) {
            terminal_buffer[y * VGA_WIDTH + x] = vga_entry(' ', terminal_color);
        }
    }
}

func terminal_setcolor :: (color :: uint8) -> void {
    terminal_color = color;
}

func terminal_getcolor :: () -> uint8 {
    return terminal_color;
}

// Draws / erases a static underscore cursor at the current cursor cell. The
// cursor always sits on a blank cell (the next write position), so erasing with
// a space is safe and does not clobber any printed glyph.
func terminal_erase_cursor :: () -> void {
    if (terminal_cursor_enabled) {
        terminal_putentryat(' ', terminal_color, terminal_column, terminal_row);
    }
}

func terminal_draw_cursor :: () -> void {
    if (terminal_cursor_enabled) {
        terminal_putentryat('_', terminal_color, terminal_column, terminal_row);
    }
}

// Writes a real character into a specific cell (no cursor movement). Lets the
// shell restore the glyph a cursor was covering when it moves away.
func terminal_putcell :: (row :: usize, col :: usize, ch :: uint8) -> void {
    if (row < VGA_HEIGHT && col < VGA_WIDTH) {
        terminal_buffer[row * VGA_WIDTH + col] = vga_entry(ch, terminal_color);
    }
}

// Enables or disables the static underscore cursor, redrawing immediately.
func terminal_setcursor :: (enabled :: bool) -> void {
    if (enabled == terminal_cursor_enabled) {
        return;
    }
    terminal_cursor_enabled = enabled;
    if (enabled) {
        terminal_draw_cursor();
    } else {
        terminal_erase_cursor();
    }
}

// Places the underscore cursor at an absolute (row, col), clamped to the screen.
// Does not erase the previous cell: the shell restores that cell's real glyph
// via `terminal_putcell` before moving, so the character under the cursor shows
// through in graphics mode and is recovered in text mode.
func terminal_setcursorpos :: (row :: usize, col :: usize) -> void {
    terminal_row = row;
    terminal_column = col;
    if (terminal_row >= VGA_HEIGHT) {
        terminal_row = VGA_HEIGHT - 1uz;
    }
    if (terminal_column >= VGA_WIDTH) {
        terminal_column = VGA_WIDTH - 1uz;
    }
    terminal_draw_cursor();
}

// Screen geometry / current cursor row, so the shell can compute wrap layout.
func terminal_getwidth :: () -> usize {
    return VGA_WIDTH;
}

func terminal_getrow :: () -> usize {
    return terminal_row;
}

// Clears the whole screen to blank cells with the current color and homes the
// cursor to the top-left, redrawing the underscore if enabled.
func terminal_clear :: () -> void {
    for (let y :: usize = 0uz; y < VGA_HEIGHT; y += 1uz) {
        for (let x :: usize = 0uz; x < VGA_WIDTH; x += 1uz) {
            terminal_buffer[y * VGA_WIDTH + x] = vga_entry(' ', terminal_color);
        }
    }
    terminal_row = 0uz;
    terminal_column = 0uz;
    terminal_draw_cursor();
}

func terminal_push_line :: () -> void {
    for (let y :: usize = 1uz; y < VGA_HEIGHT; y += 1uz) {
        for (let x :: usize = 0uz; x < VGA_WIDTH; x += 1uz) {
            terminal_buffer[(y - 1uz) * VGA_WIDTH + x] = terminal_buffer[y * VGA_WIDTH + x];
        }
    }

    for (let x :: usize = 0uz; x < VGA_WIDTH; x += 1uz) {
        terminal_buffer[(VGA_HEIGHT - 1uz) * VGA_WIDTH + x] = vga_entry(' ', terminal_color);
    }
}

func terminal_putentryat :: (c :: uint8, color :: uint8, x :: usize, y :: usize) -> void {
    terminal_buffer[y * VGA_WIDTH + x] = vga_entry(c, color);
}

func terminal_putchar :: (c :: uint8) -> void {
    terminal_erase_cursor();

    if (c == '\n') {
        terminal_column = 0uz;
        terminal_row += 1uz;
    } else if (c == '\r') {
        terminal_column = 0uz;
    } else {
        terminal_putentryat(c, terminal_color, terminal_column, terminal_row);
        terminal_column += 1uz;
        if (terminal_column == VGA_WIDTH) {
            terminal_column = 0uz;
            terminal_row += 1uz;
        }
    }

    // Once the cursor advances past the last row, scroll everything up by one
    // line and keep the cursor parked on the (now cleared) bottom row.
    if (terminal_row == VGA_HEIGHT) {
        terminal_push_line();
        terminal_row = VGA_HEIGHT - 1uz;
    }

    terminal_draw_cursor();
}

// Removes the last written character: moves the cursor back one cell and clears
// it. No-op when the cursor is at the very start of the screen. Scrolled-off
// lines are not restored.
func terminal_remove_last :: () -> void {
    if (terminal_column == 0uz && terminal_row == 0uz) {
        return;
    }

    terminal_erase_cursor();

    if (terminal_column == 0uz) {
        terminal_row -= 1uz;
        terminal_column = VGA_WIDTH - 1uz;
    } else {
        terminal_column -= 1uz;
    }

    terminal_putentryat(' ', terminal_color, terminal_column, terminal_row);
    terminal_draw_cursor();
}

func terminal_write :: (data :: ptr[const uint8], size :: usize) -> void {
    for (let i :: usize = 0uz; i < size; i += 1uz) {
        terminal_putchar(data[i]);
    }
}

func terminal_write_cstr :: (data :: ptr[const uint8]) -> void {
    let len :: usize = strlen(data);
    for (let i :: usize = 0uz; i < len; i += 1uz) {
        terminal_putchar(data[i]);
    }
}

// Prints `value` as uppercase hexadecimal with a "0x" prefix (no leading zeros).
func terminal_write_uint32_hex :: (value :: uint32) -> void {
    let buffer :: [uint8 : 16u];
    terminal_putchar('0');
    terminal_putchar('x');
    itoa(value as int32, @buffer[0uz] as ptr[uint8], 16);
    terminal_write_cstr(@buffer[0uz] as ptr[const uint8]);
}

// Prints `value` in base 10, with no leading zeros (zero prints as "0").
func terminal_write_uint32 :: (value :: uint32) -> void {
    let buffer :: [uint8 : 16u];
    itoa(value as int32, @buffer[0uz] as ptr[uint8], 10);
    terminal_write_cstr(@buffer[0uz] as ptr[const uint8]);
}

// Prints a signed 32-bit value in base 10.
func terminal_write_int :: (value :: int32) -> void {
    let buffer :: [uint8 : 16u];
    itoa(value, @buffer[0uz] as ptr[uint8], 10);
    terminal_write_cstr(@buffer[0uz] as ptr[const uint8]);
}

// Prints an unsigned 32-bit value in the given base (2..16).
func terminal_write_uint :: (value :: uint32, radix :: int32) -> void {
    let buffer :: [uint8 : 16u];
    utoa(value, @buffer[0uz] as ptr[uint8], radix);
    terminal_write_cstr(@buffer[0uz] as ptr[const uint8]);
}

func terminal_write_string :: (data :: const string&) -> void {
    let len :: const usize = #data;
    for (let i :: usize = 0uz; i < len; i += 1uz) {
        terminal_putchar(data[i]);
    }
}
