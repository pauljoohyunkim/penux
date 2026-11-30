.globl outb
outb:
    movw 4(%esp), %dx     # port (uint16)
    movb 8(%esp), %al     # value (uint8)
    outb %al, %dx
    ret

.globl inb
inb:
    movw 4(%esp), %dx     # port (uint16)
    xorl %eax, %eax
    inb %dx, %al
    ret

.globl enable_interrupts
enable_interrupts:
    sti
    ret

.globl isr_kbd_stub
.extern on_keyboard_irq

isr_kbd_stub:
    pushal
    call on_keyboard_irq
    popal
    iret

.globl isr_kbd_stub_addr
isr_kbd_stub_addr:
    .long isr_kbd_stub
