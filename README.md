# penux - Paul's Entertainment-NUX

![Penux Screenshot](./assets/screenshot.png)

An operating system with stoooooooopid name.

## What is this?
`penux` is a ring-0 monolithic operating system for x86 architecture written primarily in [PP](https://github.com/pauljoohyunkim/pp), my own custom programming language.

## What can it do?
I am not sure... At least it prints stuff and responds to key presses of now!

(Currently it contains memory management feature underneath however!)

## Build Guide
Even though written in mostly assembly and PP language,
it still requires a linker from cross-compiler toolchain.

### Prerequisite

* `i686-elf-gcc`
    * I adapted the guide in [OSDEV Wiki GCC Cross Compiler - The Build](https://wiki.osdev.org/GCC_Cross-Compiler#The_Build),
but you can use your own baremetal cross compiler shipped with your own Linux distribution if available.
* `pp`
    * Clone [PP](https://github.com/pauljoohyunkim/pp).
    * Make sure you have prerequisites for building PP compiler.
    * `make install PREFIX=~/.local` to install to `~/.local/bin/pp`, or whichever path you choose.
    * Make sure that `pp` is available via PATH variable.

### Building Penux Kernel
To actually build the kernel, just run `make`.
If successful, you should find penux in `output/penux`.

### Running Penux Kernel
To run the Penux kernel, make sure that `qemu-system-i386` is available, then you can run it by
`qemu-system-i386 -kernel output/penux`.



