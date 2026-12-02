PPLANG=pplang
AS=as
CC=i686-elf-gcc
PPCFLAGS=--freestanding --target i386-unknown-linux-gnu -c


SRC=src
OUTPUT=output

# Order matters here!
PPIFLAGS = --ppi $(SRC)/kernel/pp/tty.ppi \
		   --ppi $(SRC)/kernel/pp/gdt.ppi \
		   --ppi $(SRC)/kernel/pp/idt.ppi \
		   --ppi $(SRC)/kernel/pp/io_kb.ppi \
		   --ppi $(SRC)/kernel/pp/io_kb_as.ppi \
		   --ppi $(SRC)/kernel/pp/load_gdt_as.ppi \
		   --ppi $(SRC)/kernel/pp/load_idt_as.ppi \
		   --ppi $(SRC)/kernel/pp/boot_as.ppi \
		   --ppi $(SRC)/kernel/pp/runtime_as.ppi \
		   --ppi $(SRC)/kernel/pp/heap.ppi \
		   --ppi $(SRC)/kernel/pp/linker_ld.ppi \
		   --ppi $(SRC)/kernel/pp/vga.ppi \
		   --ppi $(SRC)/kernel/pp/vga_font.ppi \
		   --ppi $(SRC)/libk/pp/string.ppi \
		   --ppi $(SRC)/libk/pp/stdlib.ppi

TARGET=$(OUTPUT)/penux

AS_KERNEL_SRCS=$(wildcard $(SRC)/kernel/as/*.s)
PP_KERNEL_SRCS=$(wildcard $(SRC)/kernel/pp/*.pp)
AS_KERNEL_OBJS=$(patsubst $(SRC)/kernel/as/%.s, $(SRC)/kernel/as/%.o, $(AS_KERNEL_SRCS))
PP_KERNEL_OBJS=$(patsubst $(SRC)/kernel/pp/%.pp, $(SRC)/kernel/pp/%.o, $(PP_KERNEL_SRCS))

PP_LIBK_SRCS=$(wildcard $(SRC)/libk/pp/*.pp)
PP_LIBK_OBJS=$(patsubst $(SRC)/libk/pp/%.pp, $(SRC)/libk/pp/%.o, $(PP_LIBK_SRCS))

penux: $(TARGET)

$(TARGET): $(AS_KERNEL_OBJS) $(PP_KERNEL_OBJS) $(PP_LIBK_OBJS)
	$(CC) -T $(SRC)/kernel/linker.ld -o $@ -ffreestanding -O2 -nostdlib $^ -lgcc

$(SRC)/kernel/as/%.o: $(SRC)/kernel/as/%.s
	$(AS) --32 $< -o $@

$(SRC)/kernel/pp/%.o: $(SRC)/kernel/pp/%.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

$(SRC)/libk/pp/%.o: $(SRC)/libk/pp/%.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

clean:
	$(RM) $(SRC)/kernel/*/*.o $(OUTPUT)/*

.PHONY: clean penux
