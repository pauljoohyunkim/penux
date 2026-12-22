
enum VGA_IO_PORTS :: uint16 {
    VGA_AC_INDEX_DATA   = 0x3C0us,
    VGA_MISC_WRITE      = 0x3C2us,
    VGA_SEQ_INDEX       = 0x3C4us,
    VGA_SEQ_DATA        = 0x3C5us,
    VGA_DAC_MASK        = 0x3C6us,
    VGA_DAC_WRITE_INDEX = 0x3C8us,
    VGA_DAC_DATA        = 0x3C9us,
    VGA_GC_INDEX        = 0x3CEus,
    VGA_GC_DATA         = 0x3CFus,
    VGA_CRTC_INDEX      = 0x3D4us,
    VGA_CRTC_DATA       = 0x3D5us,
    VGA_INPUT_STAT_1    = 0x3DAus
}

constant VGA_AC_PALETTE_ENABLE :: uint8 = 0x20uss;

constant VGA_MODE13_FB_ADDR :: uint32 = 0xA0000u;
constant VGA_MODE13_WIDTH :: usize = 320uz;
constant VGA_MODE13_HEIGHT :: usize = 200uz;
constant VGA_MODE13_FB_SIZE :: usize = VGA_MODE13_WIDTH * VGA_MODE13_HEIGHT;

let vga_terminal_row :: usize;
let vga_terminal_column :: usize;
let vga_terminal_color :: uint8;
let vga_background_color :: uint8;
let vga_terminal_cursor_enabled :: bool = false;

// Mode 0x13 register value sets
constant VGA_M13_MISC_VAL :: uint8 = 0x63uss;
constant VGA_M13_DAC_MASK :: uint8 = 0xFFuss;

constant VGA_M13_SEQ_COUNT :: uint8 = 5uss;
constant VGA_M13_CRTC_COUNT :: uint8 = 25uss;
constant VGA_M13_GC_COUNT :: uint8 = 9uss;
constant VGA_M13_AC_COUNT :: uint8 = 21uss;

let vga_is_m13 :: bool = false;
// The framebuffer is memory-mapped hardware, so accesses go through a volatile pointer.
let vga_frame_buffer :: ptr[volatile uint8] = VGA_MODE13_FB_ADDR as ptr[volatile uint8];
let vga_back_buffer :: ptr[uint8] = nullptr[uint8];

func write_regs :: (idx_port :: uint16, data_port :: uint16, vals :: ptr[const uint8], count :: uint8) -> void {
    for (let i :: uint8 = 0uss; i < count; i += 1uss) {
        outb(idx_port, i);
        outb(data_port, vals[i as usize]);
    }
}

func vga_setup_mode13 :: () -> void {
    // http://www.osdever.net/FreeVGA/vga/seqreg.htm
    let seq_vals :: const [uint8 : VGA_M13_SEQ_COUNT] = [uint8 : VGA_M13_SEQ_COUNT;
        0x03uss,        
        0x01uss,        // Dot mode: 8 dots per character
        0x0Fuss,        // Enable all memory plane for writing
        0x00uss,
        0x0Euss         // Chain 4 + sequential access in bitmap + extended memory 64kb -> 256kb
    ];

    // http://www.osdever.net/FreeVGA/vga/crtcreg.htm
    let crtc_vals :: const [uint8 : VGA_M13_CRTC_COUNT] = [uint8 : VGA_M13_CRTC_COUNT;
        0x5Fuss, 0x4Fuss, 0x50uss, 0x82uss, 0x54uss, 0x80uss, 0xBFuss, 0x1Fuss,
        0x00uss, 0x41uss, 0x00uss, 0x00uss, 0x00uss, 0x00uss, 0x00uss, 0x00uss,
        0x9Cuss, 0x0Euss, 0x8Fuss, 0x28uss, 0x40uss, 0x96uss, 0xB9uss, 0xA3uss,
        0xFFuss
    ];

    // http://www.osdever.net/FreeVGA/vga/graphreg.htm
    let gc_vals :: const [uint8 : VGA_M13_GC_COUNT] = [uint8 : VGA_M13_GC_COUNT;
        0x00uss, 0x00uss, 0x00uss, 0x00uss, 0x00uss, 0x40uss, 0x05uss, 0x0Fuss,
        0xFFuss
    ];

    // http://www.osdever.net/FreeVGA/vga/attrreg.htm
    let ac_vals :: const [uint8 : VGA_M13_AC_COUNT] = [uint8 : VGA_M13_AC_COUNT;
        0x00uss, 0x01uss, 0x02uss, 0x03uss, 0x04uss, 0x05uss, 0x06uss, 0x07uss,
        0x08uss, 0x09uss, 0x0Auss, 0x0Buss, 0x0Cuss, 0x0Duss, 0x0Euss, 0x0Fuss,
        0x41uss, 0x00uss, 0x0Fuss, 0x00uss, 0x00uss
    ];

    // 1. Set misc output
    outb(VGA_IO_PORTS::VGA_MISC_WRITE as uint16, VGA_M13_MISC_VAL);

    // 2. Sequencer
    write_regs(VGA_IO_PORTS::VGA_SEQ_INDEX as uint16, VGA_IO_PORTS::VGA_SEQ_DATA as uint16, @seq_vals[0uz], VGA_M13_SEQ_COUNT);

    // 3. Unlock CRTC registers
    outb(VGA_IO_PORTS::VGA_CRTC_INDEX as uint16, 0x11uss);
    let crtc11 :: uint8 = inb(VGA_IO_PORTS::VGA_CRTC_DATA as uint16);
    outb(VGA_IO_PORTS::VGA_CRTC_DATA as uint16, (crtc11 & (~0x80uss)));

    write_regs(VGA_IO_PORTS::VGA_CRTC_INDEX as uint16, VGA_IO_PORTS::VGA_CRTC_DATA as uint16, @crtc_vals[0uz], VGA_M13_CRTC_COUNT);

    outb(VGA_IO_PORTS::VGA_CRTC_INDEX as uint16, 0x11uss);
    crtc11 = inb(VGA_IO_PORTS::VGA_CRTC_DATA as uint16);
    outb(VGA_IO_PORTS::VGA_CRTC_DATA as uint16, (crtc11 & 0x80uss));

    // 4. Graphics Controller
    write_regs(VGA_IO_PORTS::VGA_GC_INDEX as uint16, VGA_IO_PORTS::VGA_GC_DATA as uint16, @gc_vals[0uz], VGA_M13_GC_COUNT);

    // 5. Attribute Controller registers
    for (let i :: uint8 = 0uss; i < VGA_M13_AC_COUNT; i += 1uss) {
        // Reset flip-flop via 0x3DA first
        inb(VGA_IO_PORTS::VGA_INPUT_STAT_1 as uint16);
        outb(VGA_IO_PORTS::VGA_AC_INDEX_DATA as uint16, i);
        outb(VGA_IO_PORTS::VGA_AC_INDEX_DATA as uint16, ac_vals[i as usize]);
    }

    // Re-enable display output on AC
    inb(VGA_IO_PORTS::VGA_INPUT_STAT_1 as uint16);
    outb(VGA_IO_PORTS::VGA_AC_INDEX_DATA as uint16, VGA_AC_PALETTE_ENABLE);

    outb(VGA_IO_PORTS::VGA_DAC_MASK as uint16, VGA_M13_DAC_MASK);

    // Allocate back buffer
    if (vga_back_buffer == nullptr[uint8]) {
        vga_back_buffer = kmalloc(VGA_MODE13_FB_SIZE) as ptr[uint8];
    }

    vga_terminal_row = 0uz;
    vga_terminal_column = 0uz;
    vga_terminal_color = VGA_Color::WHITE as uint8;
    vga_background_color = VGA_Color::BLACK as uint8;

    vga_is_m13 = true;
}

func vga_terminal_setcolor :: (color :: uint8) -> void {
    vga_terminal_color = color;
}

func vga_terminal_getcolor :: () -> uint8 {
    return vga_terminal_color;
}

func vga_update :: () -> void {
    // Optimization by copying 32bit at a time
    let vga_frame_buffer_puint32 :: ptr[volatile uint32] = vga_frame_buffer as ptr[volatile uint32];
    let vga_back_buffer_puint32 :: ptr[uint32] = vga_back_buffer as ptr[uint32];

    let n_iter :: usize = VGA_MODE13_FB_SIZE / 4uz;

    for (let i :: usize = 0uz; i < n_iter; i += 1uz) {
        vga_frame_buffer_puint32[i] = vga_back_buffer_puint32[i];
    }
}

func vga_fill_screen :: (color :: uint8) -> void {
    for (let i :: usize = 0uz; i < VGA_MODE13_FB_SIZE; i += 1uz) {
        vga_back_buffer[i] = color;
    }

    // Remember the background so character cells can be cleared to it.
    vga_background_color = color;
}

func vga_put_pixel :: (pos_x :: usize, pos_y :: usize, color :: uint8) -> void {
    vga_back_buffer[VGA_MODE13_WIDTH * pos_y + pos_x] = color;
}

func vga_putentryat :: (c :: uint8, color :: uint8, x :: usize, y :: usize) -> void {
    let char_font :: const [uint8 : CHAR_HEIGHT]& = vga_fonts[c as usize];

    for (let row :: usize = 0uz; row < #char_font; row += 1uz) {
        let bits :: uint8 = char_font[row];
        for (let col :: usize = 0uz; col < 8uz; col += 1uz) {
            let shift :: uint8 = (7uz - col) as uint8;
            if ((bits & (1uss << shift)) != 0uss) {
                let pix_x :: usize = x + col;
                let pix_y :: usize = y + row;
                if (pix_x < VGA_MODE13_WIDTH && pix_y < VGA_MODE13_HEIGHT) {
                    vga_back_buffer[VGA_MODE13_WIDTH * pix_y + pix_x] = color;
                }
            }
        }
    }
}

// Number of character cells that fit across / down the mode-13 screen.
constant VGA_TERMINAL_COLS :: usize = VGA_MODE13_WIDTH / CHAR_WIDTH;
constant VGA_TERMINAL_ROWS :: usize = VGA_MODE13_HEIGHT / CHAR_HEIGHT;

// Fills a `w` x `h` rectangle of pixels with `color`, clipped to the screen.
func vga_fill_rect :: (pos_x :: usize, pos_y :: usize, w :: usize, h :: usize, color :: uint8) -> void {
    for (let row :: usize = 0uz; row < h; row += 1uz) {
        for (let col :: usize = 0uz; col < w; col += 1uz) {
            let pix_x :: usize = pos_x + col;
            let pix_y :: usize = pos_y + row;
            if (pix_x < VGA_MODE13_WIDTH && pix_y < VGA_MODE13_HEIGHT) {
                vga_back_buffer[VGA_MODE13_WIDTH * pix_y + pix_x] = color;
            }
        }
    }
}

func vga_terminal_push_line :: () -> void {
    let vga_back_buffer_puint32 :: ptr[uint32] = vga_back_buffer as ptr[uint32];

    let src_start :: usize = (CHAR_HEIGHT * VGA_MODE13_WIDTH) / 4uz;
    let total_words :: usize = ((VGA_MODE13_HEIGHT - CHAR_HEIGHT) * VGA_MODE13_WIDTH) / 4uz;

    for (let i :: usize = 0uz; i < total_words; i += 1uz) {
        vga_back_buffer_puint32[i] = vga_back_buffer_puint32[src_start + i];
    }

    // Clear the now-vacated bottom character cell.
    vga_fill_rect(0uz, (VGA_TERMINAL_ROWS - 1uz) * CHAR_HEIGHT, VGA_MODE13_WIDTH, CHAR_HEIGHT, vga_background_color);
}

// Draws `c` at the current terminal cursor cell, advancing the cursor. Mirrors
// `terminal_putchar`, but scales the character cell up to pixel coordinates for
// `vga_putentryat`. The cell is first cleared to the background color, then the
// glyph is drawn and the frame is pushed to the VGA framebuffer. This is a
// convenience path, not a speed-optimized one (it updates on every character).
// Draws / erases a static underscore cursor at the current cursor cell. The
// cursor always sits on a blank cell (the next write position), so erasing by
// refilling the cell with the background color is safe.
func vga_terminal_erase_cursor :: () -> void {
    if (vga_terminal_cursor_enabled) {
        let cell_x :: usize = vga_terminal_column * CHAR_WIDTH;
        let cell_y :: usize = vga_terminal_row * CHAR_HEIGHT;
        vga_fill_rect(cell_x, cell_y, CHAR_WIDTH, CHAR_HEIGHT, vga_background_color);
    }
}

func vga_terminal_draw_cursor :: () -> void {
    if (vga_terminal_cursor_enabled) {
        let cell_x :: usize = vga_terminal_column * CHAR_WIDTH;
        let cell_y :: usize = vga_terminal_row * CHAR_HEIGHT;
        // Non-destructive: only set the bottom-row underscore pixels, leaving the
        // glyph already in the cell visible above it.
        vga_putentryat('_', vga_terminal_color, cell_x, cell_y);
    }
}

// Writes a real character into a specific cell (no cursor movement). Lets the
// shell restore the glyph a cursor was covering when it moves away.
func vga_terminal_putcell :: (row :: usize, col :: usize, ch :: uint8) -> void {
    if (row < VGA_TERMINAL_ROWS && col < VGA_TERMINAL_COLS) {
        let cell_x :: usize = col * CHAR_WIDTH;
        let cell_y :: usize = row * CHAR_HEIGHT;
        vga_fill_rect(cell_x, cell_y, CHAR_WIDTH, CHAR_HEIGHT, vga_background_color);
        vga_putentryat(ch, vga_terminal_color, cell_x, cell_y);
    }
}

// Enables or disables the static underscore cursor, redrawing immediately.
func vga_terminal_setcursor :: (enabled :: bool) -> void {
    if (enabled == vga_terminal_cursor_enabled) {
        return;
    }
    vga_terminal_cursor_enabled = enabled;
    if (enabled) {
        vga_terminal_draw_cursor();
    } else {
        vga_terminal_erase_cursor();
    }
}

// Places the underscore cursor at an absolute (row, col), clamped to the screen.
// Does not erase the previous cell: the shell restores that cell's real glyph
// via `vga_terminal_putcell` before moving.
func vga_terminal_setcursorpos :: (row :: usize, col :: usize) -> void {
    vga_terminal_row = row;
    vga_terminal_column = col;
    if (vga_terminal_row >= VGA_TERMINAL_ROWS) {
        vga_terminal_row = VGA_TERMINAL_ROWS - 1uz;
    }
    if (vga_terminal_column >= VGA_TERMINAL_COLS) {
        vga_terminal_column = VGA_TERMINAL_COLS - 1uz;
    }
    vga_terminal_draw_cursor();
}

// Screen geometry / current cursor row, so the shell can compute wrap layout.
func vga_terminal_getwidth :: () -> usize {
    return VGA_TERMINAL_COLS;
}

func vga_terminal_getrow :: () -> usize {
    return vga_terminal_row;
}

// Clears the whole screen to the background color and homes the cursor to the
// top-left, redrawing the underscore if enabled.
func vga_terminal_clear :: () -> void {
    vga_fill_screen(vga_background_color);
    vga_terminal_row = 0uz;
    vga_terminal_column = 0uz;
    vga_terminal_draw_cursor();
}

func vga_terminal_putchar :: (c :: uint8) -> void {
    vga_terminal_erase_cursor();

    if (c == '\n') {
        vga_terminal_column = 0uz;
        vga_terminal_row += 1uz;
    } else if (c == '\r') {
        vga_terminal_column = 0uz;
    } else {
        let cell_x :: usize = vga_terminal_column * CHAR_WIDTH;
        let cell_y :: usize = vga_terminal_row * CHAR_HEIGHT;
        vga_fill_rect(cell_x, cell_y, CHAR_WIDTH, CHAR_HEIGHT, vga_background_color);
        vga_putentryat(c, vga_terminal_color, cell_x, cell_y);
        vga_terminal_column += 1uz;
        if (vga_terminal_column == VGA_TERMINAL_COLS) {
            vga_terminal_column = 0uz;
            vga_terminal_row += 1uz;
        }
    }

    // Once the cursor advances past the last row, scroll everything up by one
    // cell and keep the cursor parked on the (now cleared) bottom row.
    if (vga_terminal_row == VGA_TERMINAL_ROWS) {
        vga_terminal_push_line();
        vga_terminal_row = VGA_TERMINAL_ROWS - 1uz;
    }

    vga_terminal_draw_cursor();
}

// Removes the last written character: moves the cursor back one cell and clears
// it to the background color. No-op when the cursor is at the very start of the
// screen. Scrolled-off lines are not restored.
func vga_terminal_remove_last :: () -> void {
    if (vga_terminal_column == 0uz && vga_terminal_row == 0uz) {
        return;
    }

    vga_terminal_erase_cursor();

    if (vga_terminal_column == 0uz) {
        vga_terminal_row -= 1uz;
        vga_terminal_column = VGA_TERMINAL_COLS - 1uz;
    } else {
        vga_terminal_column -= 1uz;
    }

    let cell_x :: usize = vga_terminal_column * CHAR_WIDTH;
    let cell_y :: usize = vga_terminal_row * CHAR_HEIGHT;
    vga_fill_rect(cell_x, cell_y, CHAR_WIDTH, CHAR_HEIGHT, vga_background_color);
    vga_terminal_draw_cursor();
}

// Draws a null-terminated string starting at the current terminal cursor.
func vga_terminal_write_cstr :: (data :: ptr[const uint8]) -> void {
    let len :: usize = strlen(data);
    for (let i :: usize = 0uz; i < len; i += 1uz) {
        vga_terminal_putchar(data[i]);
    }
}

// Draws `size` bytes starting at the current terminal cursor.
func vga_terminal_write :: (data :: ptr[const uint8], size :: usize) -> void {
    for (let i :: usize = 0uz; i < size; i += 1uz) {
        vga_terminal_putchar(data[i]);
    }
}

// String is only to be used after setting up heap.
func vga_terminal_write_string :: (data :: const string&) -> void {
    let len :: const usize = #data;
    for (let i :: usize = 0uz; i < len; i += 1uz) {
        vga_terminal_putchar(data[i]);
    }
}

// Draws a signed 32-bit value in base 10 at the current terminal cursor.
func vga_terminal_write_int :: (value :: int32) -> void {
    let buffer :: [uint8 : 16u];
    itoa(value, @buffer[0uz] as ptr[uint8], 10);
    vga_terminal_write_cstr(@buffer[0uz] as ptr[const uint8]);
}

// Draws an unsigned 32-bit value in the given base (2..16) at the cursor.
func vga_terminal_write_uint :: (value :: uint32, radix :: int32) -> void {
    let buffer :: [uint8 : 16u];
    utoa(value, @buffer[0uz] as ptr[uint8], radix);
    vga_terminal_write_cstr(@buffer[0uz] as ptr[const uint8]);
}
