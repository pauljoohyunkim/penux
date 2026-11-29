let idt :: [idt_entry : 256u];
let idtr_val :: idtr;

func fillIdtEntry :: (handler_addr :: uint32, n :: usize) -> void {
    idt[n].isr_low = (handler_addr & 0xFFFFu) as uint16;
    idt[n].kernel_cs = 0x08us;
    idt[n].reserved = 0uss;
    idt[n].attriutes = 0x8Euss;
    idt[n].isr_high = ((handler_addr >> 16u) & 0xFFFFu) as uint16;
}