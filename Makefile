PPLANG=pplang
AS=as
CC=i686-elf-gcc
PPCFLAGS=--freestanding --target i386-unknown-linux-gnu -c


SRC=src
OUTPUT=output

# Order matters here!
PPIFLAGS = --ppi $(SRC)/kernel/tty.ppi \
		   --ppi $(SRC)/kernel/gdt.ppi

TARGET=$(OUTPUT)/penux

penux: $(TARGET)

$(TARGET): $(SRC)/kernel/boot.o $(SRC)/kernel/kernel.o $(SRC)/kernel/tty.o $(SRC)/kernel/gdt.o $(SRC)/kernel/load_gdt.o
	$(CC) -T $(SRC)/kernel/linker.ld -o $@ -ffreestanding -O2 -nostdlib $^ -lgcc

$(SRC)/kernel/boot.o: $(SRC)/kernel/boot.s
	$(AS) --32 $< -o $@
$(SRC)/kernel/load_gdt.o: $(SRC)/kernel/load_gdt.s
	$(AS) --32 $< -o $@
$(SRC)/kernel/kernel.o: $(SRC)/kernel/kernel.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@
$(SRC)/kernel/tty.o: $(SRC)/kernel/tty.pp
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@
$(SRC)/kernel/gdt.o: $(SRC)/kernel/gdt.pp $(SRC)/kernel/gdt.ppi
	$(PPLANG) $(PPCFLAGS) $(PPIFLAGS) $< -o $@

clean:
	$(RM) $(SRC)/kernel/*.o $(OUTPUT)/*

.PHONY: clean penux
