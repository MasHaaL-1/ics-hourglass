#!/usr/bin/env python3
"""
CT124-3-1 Integrated Computer Systems - Hourglass shape (Python version)

Draws the same hourglass as the NASM version (hourglass.asm), with the same rules:
  - enter a size from 7 to 35
  - an even size is changed to the next odd size (so there is a centre row)
  - 0 exits the program

Run : python3 hourglass.py     (Python 3.8 or newer)
"""
import re

MIN_SIZE = 7
MAX_SIZE = 35

OUTLINE = "\033[38;5;220m"   # yellow outline
SAND = "\033[38;5;94m"       # brown sand
RESET = "\033[0m"


def read_size():
    """Ask until the user gives a valid size, or 0 to exit."""
    while True:
        text = input(f"Enter hourglass size ({MIN_SIZE}-{MAX_SIZE}), or 0 to exit: ").strip()

        # Only plain digits, with an optional + or - sign
        if not re.fullmatch(r"[+-]?[0-9]+", text):
            print("Please enter a valid size.")
            continue

        value = int(text)
        if value == 0:
            return 0
        if value < MIN_SIZE:
            print(f"Hourglass size is too low. Try {MIN_SIZE} or higher.")
        elif value > MAX_SIZE:
            print(f"Hourglass size is too high. Try {MAX_SIZE} or lower.")
        else:
            return value


def draw_hourglass(size):
    """Print the hourglass. Each cell is two characters wide."""
    middle = size // 2
    sand_start = size - max(2, size // 4)

    for row in range(size):
        edge = min(row, size - 1 - row)        # distance of the outline from the left
        right_edge = size - 1 - edge           # distance of the outline from the right

        line = ""
        for col in range(size):
            if row == 0 or row == size - 1 or col == edge or col == right_edge:
                line += f"{OUTLINE}* {RESET}"  # top, bottom and the sloping outline
            elif row > middle and row >= sand_start and edge < col < right_edge:
                line += f"{SAND}* {RESET}"     # sand in the lower part
            else:
                line += "  "                   # empty space
        print(line)


def main():
    try:
        while True:
            size = read_size()
            if size == 0:
                break
            if size % 2 == 0:
                size += 1
                print(f"Even size has no center row, so the size was changed to {size}")
            draw_hourglass(size)
    except EOFError:                            # input ended, for example Ctrl+D
        pass


if __name__ == "__main__":
    main()
