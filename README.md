# Hourglass Shape (Python and NASM Assembly)

An hourglass made of `*` characters, with coloured sand. The same program is written in Python (`hourglass.py`) and in x86-64 assembly for Linux (`hourglass.asm`), so the two can be compared.

Team coursework project for Integrated Computer Systems (CT124-3-1). This repository contains the hourglass part only.

## Rules

- Enter a size from 7 to 35.
- An even size is changed to the next odd size, so the shape has a centre row.
- Enter 0 to exit.

## Run the Python version

Requires Python 3.8 or newer.

```bash
python3 hourglass.py
```

## Run the assembly version (Linux or WSL)

Requires `nasm` and `binutils` (for `ld`).

```bash
sudo apt update
sudo apt install nasm binutils

nasm -f elf64 hourglass.asm -o hourglass.o
ld hourglass.o -o hourglass
./hourglass
```

The sand colours need a terminal that supports 256 colours.
