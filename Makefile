PPLANG=pplang
AS=as
CC=i686-elf-gcc
PPCFLAGS=--freestanding --target i386-unknown-linux-gnu -c

SRC=src
OUTPUT=output

TARGET=$(OUTPUT)/penux

penux: $(TARGET)

$(TARGET): $(SRC)/kernel/boot.o $(SRC)/kernel/kernel.o
	$(CC) -T $(SRC)/kernel/linker.ld -o $@ -ffreestanding -O2 -nostdlib $^ -lgcc

$(SRC)/kernel/boot.o: $(SRC)/kernel/boot.s
	$(AS) --32 $< -o $@
$(SRC)/kernel/kernel.o: $(SRC)/kernel/kernel.pp
	$(PPLANG) $(PPCFLAGS) $< -o $@
$(SRC)/kernel/gdt.o: $(SRC)/kernel/gdt.pp $(SRC)/kernel/gdt.ppi
	$(PPLANG) $(PPCFLAGS) --ppi $(SRC)/kernel/gdt.ppi $< -o $@

clean:
	$(RM) $(SRC)/kernel/*.o

.PHONY: clean penux
