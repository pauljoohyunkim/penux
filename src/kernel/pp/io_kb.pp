enum ICW1Flags :: uint8 {
    ICW1_ICW4       = 0x01uss,     // Indicates that ICW4 will be present
    ICW1_SINGLE	    = 0x02uss,     // Single (cascade) mode
    ICW1_INTERVAL4  = 0x04uss,     // Call address interval 4 (8)
    ICW1_LEVEL      = 0x08uss,     // Level triggered (edge) mode
    ICW1_INIT       = 0x10uss      // Initialization - required!
}

enum ICW4Flags :: uint8 {
    ICW4_8086       = 0x01uss,     // 8086/88 (MCS-80/85) mode
    ICW4_AUTO       = 0x02uss,     // Auto (normal) EOI
    ICW4_BUF_SLAVE  = 0x08uss,     // Buffered mode/slave
    ICW4_BUF_MASTER = 0x0Cuss,     // Buffered mode/master
    ICW4_SFNM       = 0x10uss      // Special fully nested (not)
}

enum PIC_Port :: uint16 {
    PIC1_COMMAND = 0x20us,      // IO base address for master PIC
    PIC1_DATA    = 0x21us,
    PIC2_COMMAND = 0xA0us,      // IO base address for slave PIC
    PIC2_DATA    = 0xA1us
}

func pic_remap :: () -> void {
    // ICW1: start init sequence + ICW4 needed
    outb(PIC_Port::PIC1_COMMAND as uint16, ICW1Flags::ICW1_INIT as uint8 | ICW1Flags::ICW1_ICW4 as uint8);
    outb(PIC_Port::PIC2_COMMAND as uint16, ICW1Flags::ICW1_INIT as uint8 | ICW1Flags::ICW1_ICW4 as uint8);

    // ICW2: vector offsets (IRQ 0-7 -> 0x20..0x27, IRQ 8-15 -> 0x28..0x2F)
    outb(PIC_Port::PIC1_DATA as uint16, 0x20uss);
    outb(PIC_Port::PIC2_DATA as uint16, 0x28uss);

    // ICW3: tell master PIC slave is on IRQ 2 (0x04), slave cascade ID is 2 (0x02)
    outb(PIC_Port::PIC1_DATA as uint16, 0x04uss);
    outb(PIC_Port::PIC2_DATA as uint16, 0x02uss);

    // ICW4: 8086 mode
    outb(PIC_Port::PIC1_DATA as uint16, ICW4Flags::ICW4_8086 as uint8);
    outb(PIC_Port::PIC2_DATA as uint16, ICW4Flags::ICW4_8086 as uint8);

    // Masks: unmask only IRQ 1 on PIC1 (bit 1 = 0 -> 0xFD), mask all of PIC2 (0xFF)
    outb(PIC_Port::PIC1_DATA as uint16, 0xFDuss);
    outb(PIC_Port::PIC2_DATA as uint16, 0xFFuss);
}

let keyboard_ring_buffer :: [uint8 : 32u];
let keyboard_ring_buffer_read_idx :: usize;
let keyboard_ring_buffer_write_idx :: usize;

// Ring buffer producer
func on_keyboard_irq :: () -> void {
    let scancode :: uint8 = inb(0x60us);
    keyboard_ring_buffer[keyboard_ring_buffer_write_idx] = scancode;
    keyboard_ring_buffer_write_idx += 1uz;
    if (keyboard_ring_buffer_write_idx == #keyboard_ring_buffer) {
        keyboard_ring_buffer_write_idx = 0uz;
    }

    // EOI to master PIC
    outb(0x20us, 0x20uss);
}

lambda scancode_is_released :: (scancode :: uint8) -> bool {
    return scancode & 0x80uss != 0uss;
}

enum KeyBaseCode :: uint8 {
    ESC = 0x01uss,
    ONE,
    TWO,
    THREE,
    FOUR,
    FIVE,
    SIX,
    SEVEN,
    EIGHT,
    NINE,
    ZERO,
    MINUS,
    EQUAL,
    BACKSPACE,
    TAB,
    Q,
    W,
    E,
    R,
    T,
    Y,
    U,
    I,
    O,
    P,
    LBRACKET,
    RBRACKET,
    ENTER,
    LCTRL,
    A,
    S,
    D,
    F,
    G,
    H,
    J,
    K,
    L,
    SEMICOLON,
    APOSTROPHE,
    GRAVE,
    LSHIFT,
    BACKSLASH,
    Z,
    X,
    C,
    V,
    B,
    N,
    M,
    COMMA,
    DOT,
    SLASH,
    RSHIFT,
    KP_ASTERISK,
    LALT,
    SPACE,
    CAPSLOCK,
    F1,
    F2,
    F3,
    F4,
    F5,
    F6,
    F7,
    F8,
    F9,
    F10,
    NUMLOCK,
    SCROLLLOCK,
    KP_7,
    KP_8,
    KP_9,
    KP_MINUS,
    KP_4,
    KP_5,
    KP_6,
    KP_PLUS,
    KP_1,
    KP_2,
    KP_3,
    KP_0,
    KP_DOT,
    SYSREQ,
    F11,
    F12
}

// For keys that have ascii value (otherwise zero is returned)
lambda scancode_to_ascii :: (scancode :: uint8, shifted :: bool) -> uint8 {
    let base_code :: uint8 = scancode & 0x7Fuss;

    if (base_code == KeyBaseCode::ONE as uint8) {
        if (shifted) {
            return '!';
        } else {
            return '1';
        }
    } else if (base_code == KeyBaseCode::TWO as uint8) {
        if (shifted) {
            return '@';
        } else {
            return '2';
        }
    } else if (base_code == KeyBaseCode::THREE as uint8) {
        if (shifted) {
            return '#';
        } else {
            return '3';
        }
    } else if (base_code == KeyBaseCode::FOUR as uint8) {
        if (shifted) {
            return '$';
        } else {
            return '4';
        }
    } else if (base_code == KeyBaseCode::FIVE as uint8) {
        if (shifted) {
            return '%';
        } else {
            return '5';
        }
    } else if (base_code == KeyBaseCode::SIX as uint8) {
        if (shifted) {
            return '^';
        } else {
            return '6';
        }
    } else if (base_code == KeyBaseCode::SEVEN as uint8) {
        if (shifted) {
            return '&';
        } else {
            return '7';
        }
    } else if (base_code == KeyBaseCode::EIGHT as uint8) {
        if (shifted) {
            return '*';
        } else {
            return '8';
        }
    } else if (base_code == KeyBaseCode::NINE as uint8) {
        if (shifted) {
            return '(';
        } else {
            return '9';
        }
    } else if (base_code == KeyBaseCode::ZERO as uint8) {
        if (shifted) {
            return ')';
        } else {
            return '0';
        }
    } else if (base_code == KeyBaseCode::MINUS as uint8) {
        if (shifted) {
            return '_';
        } else {
            return '-';
        }
    } else if (base_code == KeyBaseCode::EQUAL as uint8) {
        if (shifted) {
            return '+';
        } else {
            return '=';
        }
    } else if (base_code == KeyBaseCode::BACKSPACE as uint8) {
        return '\x08';
    } else if (base_code == KeyBaseCode::TAB as uint8) {
        return '\t';
    } else if (base_code == KeyBaseCode::Q as uint8) {
        if (shifted) {
            return 'Q';
        } else {
            return 'q';
        }
    } else if (base_code == KeyBaseCode::W as uint8) {
        if (shifted) {
            return 'W';
        } else {
            return 'w';
        }
    } else if (base_code == KeyBaseCode::E as uint8) {
        if (shifted) {
            return 'E';
        } else {
            return 'e';
        }
    } else if (base_code == KeyBaseCode::R as uint8) {
        if (shifted) {
            return 'R';
        } else {
            return 'r';
        }
    } else if (base_code == KeyBaseCode::T as uint8) {
        if (shifted) {
            return 'T';
        } else {
            return 't';
        }
    } else if (base_code == KeyBaseCode::Y as uint8) {
        if (shifted) {
            return 'Y';
        } else {
            return 'y';
        }
    } else if (base_code == KeyBaseCode::U as uint8) {
        if (shifted) {
            return 'U';
        } else {
            return 'u';
        }
    } else if (base_code == KeyBaseCode::I as uint8) {
        if (shifted) {
            return 'I';
        } else {
            return 'i';
        }
    } else if (base_code == KeyBaseCode::O as uint8) {
        if (shifted) {
            return 'O';
        } else {
            return 'o';
        }
    } else if (base_code == KeyBaseCode::P as uint8) {
        if (shifted) {
            return 'P';
        } else {
            return 'p';
        }
    } else if (base_code == KeyBaseCode::LBRACKET as uint8) {
        if (shifted) {
            return '{';
        } else {
            return '[';
        }
    } else if (base_code == KeyBaseCode::RBRACKET as uint8) {
        if (shifted) {
            return '}';
        } else {
            return ']';
        }
    } else if (base_code == KeyBaseCode::ENTER as uint8) {
        return '\n';
    } else if (base_code == KeyBaseCode::A as uint8) {
        if (shifted) {
            return 'A';
        } else {
            return 'a';
        }
    } else if (base_code == KeyBaseCode::S as uint8) {
        if (shifted) {
            return 'S';
        } else {
            return 's';
        }
    } else if (base_code == KeyBaseCode::D as uint8) {
        if (shifted) {
            return 'D';
        } else {
            return 'd';
        }
    } else if (base_code == KeyBaseCode::F as uint8) {
        if (shifted) {
            return 'F';
        } else {
            return 'f';
        }
    } else if (base_code == KeyBaseCode::G as uint8) {
        if (shifted) {
            return 'G';
        } else {
            return 'g';
        }
    } else if (base_code == KeyBaseCode::H as uint8) {
        if (shifted) {
            return 'H';
        } else {
            return 'h';
        }
    } else if (base_code == KeyBaseCode::J as uint8) {
        if (shifted) {
            return 'J';
        } else {
            return 'j';
        }
    } else if (base_code == KeyBaseCode::K as uint8) {
        if (shifted) {
            return 'K';
        } else {
            return 'k';
        }
    } else if (base_code == KeyBaseCode::L as uint8) {
        if (shifted) {
            return 'L';
        } else {
            return 'l';
        }
    } else if (base_code == KeyBaseCode::SEMICOLON as uint8) {
        if (shifted) {
            return ':';
        } else {
            return ';';
        }
    } else if (base_code == KeyBaseCode::APOSTROPHE as uint8) {
        if (shifted) {
            return '\x22';
        } else {
            return '\'';
        }
    } else if (base_code == KeyBaseCode::GRAVE as uint8) {
        if (shifted) {
            return '~';
        } else {
            return '`';
        }
    } else if (base_code == KeyBaseCode::BACKSLASH as uint8) {
        if (shifted) {
            return '|';
        } else {
            return '\\';
        }
    } else if (base_code == KeyBaseCode::Z as uint8) {
        if (shifted) {
            return 'Z';
        } else {
            return 'z';
        }
    } else if (base_code == KeyBaseCode::X as uint8) {
        if (shifted) {
            return 'X';
        } else {
            return 'x';
        }
    } else if (base_code == KeyBaseCode::C as uint8) {
        if (shifted) {
            return 'C';
        } else {
            return 'c';
        }
    } else if (base_code == KeyBaseCode::V as uint8) {
        if (shifted) {
            return 'V';
        } else {
            return 'v';
        }
    } else if (base_code == KeyBaseCode::B as uint8) {
        if (shifted) {
            return 'B';
        } else {
            return 'b';
        }
    } else if (base_code == KeyBaseCode::N as uint8) {
        if (shifted) {
            return 'N';
        } else {
            return 'n';
        }
    } else if (base_code == KeyBaseCode::M as uint8) {
        if (shifted) {
            return 'M';
        } else {
            return 'm';
        }
    } else if (base_code == KeyBaseCode::COMMA as uint8) {
        if (shifted) {
            return '<';
        } else {
            return ',';
        }
    } else if (base_code == KeyBaseCode::DOT as uint8) {
        if (shifted) {
            return '>';
        } else {
            return '.';
        }
    } else if (base_code == KeyBaseCode::SLASH as uint8) {
        if (shifted) {
            return '?';
        } else {
            return '/';
        }
    } else if (base_code == KeyBaseCode::SPACE as uint8) {
        return ' ';
    } else if (base_code == KeyBaseCode::KP_ASTERISK as uint8) {
        return '*'; 
    } else if (base_code == KeyBaseCode::KP_MINUS as uint8) {
        return '-';
    } else if (base_code == KeyBaseCode::KP_PLUS as uint8) {
        return '+';
    } else if (base_code == KeyBaseCode::KP_DOT as uint8) {
        return '.';
    } else if (base_code == KeyBaseCode::KP_0 as uint8) {
        return '0';
    } else if (base_code == KeyBaseCode::KP_1 as uint8) {
        return '1';
    } else if (base_code == KeyBaseCode::KP_2 as uint8) {
        return '2';
    } else if (base_code == KeyBaseCode::KP_3 as uint8) {
        return '3';
    } else if (base_code == KeyBaseCode::KP_4 as uint8) {
        return '4';
    } else if (base_code == KeyBaseCode::KP_5 as uint8) {
        return '5';
    } else if (base_code == KeyBaseCode::KP_6 as uint8) {
        return '6';
    } else if (base_code == KeyBaseCode::KP_7 as uint8) {
        return '7';
    } else if (base_code == KeyBaseCode::KP_8 as uint8) {
        return '8';
    } else if (base_code == KeyBaseCode::KP_9 as uint8) {
        return '9';
    }
    return 0uss;
}