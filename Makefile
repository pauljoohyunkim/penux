PPLANG=pplang
AS=as
CC=i686-elf-gcc
PPCFLAGS=--target i386-unknown-linux-gnu -c


SRC=src
OUTPUT=output

# Order matters here!
PPIFLAGS = --ppi $(SRC)/kernel/pp/multiboot.ppi \
		   --ppi $(SRC)/kernel/pp/vga_text.ppi \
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
		   --ppi $(SRC)/kernel/pp/vga_m13.ppi \
		   --ppi $(SRC)/kernel/pp/vga_font.ppi \
		   --ppi $(SRC)/kernel/pp/print.ppi \
		   --ppi $(SRC)/kernel/pp/shell/shell.ppi \
		   --ppi $(SRC)/kernel/pp/shell/dispatch.ppi \
		   --ppi $(SRC)/kernel/pp/shell/help.ppi \
		   --ppi $(SRC)/kernel/pp/shell/echo.ppi \
		   --ppi $(SRC)/kernel/pp/shell/heap.ppi \
		   --ppi $(SRC)/kernel/pp/shell/clear.ppi \
		   --ppi $(SRC)/kernel/pp/shell/module.ppi \
		   --ppi $(SRC)/kernel/pp/module/module.ppi \
		   --ppi $(SRC)/kernel/pp/module/blockdev.ppi \
		   --ppi $(SRC)/kernel/pp/module/ramdisk.ppi \
		   --ppi $(SRC)/plibc/pp/generic.ppi \
		   --ppi $(SRC)/plibc/pp/string.ppi \
		   --ppi $(SRC)/plibc/pp/stdlib.ppi \
		   --ppi $(SRC)/plibc/pp/ctype.ppi

TARGET=$(OUTPUT)/penux
TARGET_ISO=$(OUTPUT)/penux.iso

AS_KERNEL_SRCS=$(wildcard $(SRC)/kernel/as/*.s)
PP_KERNEL_SRCS=$(wildcard $(SRC)/kernel/pp/*.pp)
PP_KERNEL_SHELL_SRCS=$(wildcard $(SRC)/kernel/pp/shell/*.pp)
PP_KERNEL_MODULE_SRCS=$(wildcard $(SRC)/kernel/pp/module/*.pp)
AS_KERNEL_OBJS=$(patsubst $(SRC)/kernel/as/%.s, $(SRC)/kernel/as/%.o, $(AS_KERNEL_SRCS))
PP_KERNEL_OBJS=$(patsubst $(SRC)/kernel/pp/%.pp, $(SRC)/kernel/pp/%.o, $(PP_KERNEL_SRCS))
PP_KERNEL_SHELL_OBJS=$(patsubst $(SRC)/kernel/pp/shell/%.pp, $(SRC)/kernel/pp/shell/%.o, $(PP_KERNEL_SHELL_SRCS))
PP_KERNEL_MODULE_OBJS=$(patsubst $(SRC)/kernel/pp/module/%.pp, $(SRC)/kernel/pp/module/%.o, $(PP_KERNEL_MODULE_SRCS))

PP_PLIBC_SRCS=$(wildcard $(SRC)/plibc/pp/*.pp)
PP_PLIBC_OBJS=$(patsubst $(SRC)/plibc/pp/%.pp, $(SRC)/plibc/pp/%.o, $(PP_PLIBC_SRCS))

penux: $(TARGET)
iso: $(TARGET_ISO)

$(TARGET_ISO): $(TARGET) grub.cfg
	mkdir -p isodir/boot/grub
	cp $(TARGET) isodir/boot/penux
	cp grub.cfg isodir/boot/grub/grub.cfg
	python scripts/ramdisk_gen.py isodir/boot/ramdisk.img
	grub-mkrescue -o $@ isodir


$(TARGET): $(AS_KERNEL_OBJS) $(PP_KERNEL_OBJS) $(PP_PLIBC_OBJS) $(PP_KERNEL_SHELL_OBJS) $(PP_KERNEL_MODULE_OBJS)
	$(CC) -T $(SRC)/kernel/linker.ld -o $@ -ffreestanding -O2 -nostdlib $^ -lgcc

$(SRC)/kernel/as/%.o: $(SRC)/kernel/as/%.s
	$(AS) --32 $< -o $@

$(SRC)/kernel/pp/%.o: $(SRC)/kernel/pp/%.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

$(SRC)/kernel/pp/shell/%.o: $(SRC)/kernel/pp/shell/%.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

$(SRC)/kernel/pp/module/%.o: $(SRC)/kernel/pp/module/%.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

$(SRC)/plibc/pp/%.o: $(SRC)/plibc/pp/%.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

clean:
	$(RM) $(SRC)/kernel/*/*.o $(SRC)/kernel/*/*/*.o $(OUTPUT)/*

.PHONY: clean penux iso
