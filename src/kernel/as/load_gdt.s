.globl gdt_flush
gdt_flush:
    movl 4(%esp), %eax      # pointer to 6-byte GDT descriptor
    lgdt (%eax)             # load GDTR

    movw $0x10, %ax         # ring-0 data segment selector (index 2 * 8)
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %fs
    movw %ax, %gs
    movw %ax, %ss

    ljmp $0x08, $.reload_cs # far jump to reload CS with ring-0 code selector (index 1 * 8)
.reload_cs:
    ret
