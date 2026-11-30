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
		   --ppi $(SRC)/kernel/pp/heap.ppi

TARGET=$(OUTPUT)/penux

AS_SRCS=$(wildcard $(SRC)/kernel/as/*.s)
PP_SRCS=$(wildcard $(SRC)/kernel/pp/*.pp)
AS_OBJS=$(patsubst $(SRC)/kernel/as/%.s, $(SRC)/kernel/as/%.o, $(AS_SRCS))
PP_OBJS=$(patsubst $(SRC)/kernel/pp/%.pp, $(SRC)/kernel/pp/%.o, $(PP_SRCS))

penux: $(TARGET)

$(TARGET): $(AS_OBJS) $(PP_OBJS)
	$(CC) -T $(SRC)/kernel/linker.ld -o $@ -ffreestanding -O2 -nostdlib $^ -lgcc

$(SRC)/kernel/as/%.o: $(SRC)/kernel/as/%.s
	$(AS) --32 $< -o $@

$(SRC)/kernel/pp/%.o: $(SRC)/kernel/pp/%.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

clean:
	$(RM) $(SRC)/kernel/*/*.o $(OUTPUT)/*

.PHONY: clean penux
