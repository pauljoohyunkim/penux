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