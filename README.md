# Minesweeper in Assembly
> A simple game of Minesweeper built with NASM (Netwide Assembler) for x86-64 architecture on Windows; my second Assembly project.

Welcome! As it says on the title, this program is a game of Minesweeper which has been built in Assembly, specifically NASM for x64 architecture systems on Windows. It runs within its own window and relies purely on Win64 API calls, meaning there are no external C/C++ modules used.

No AI was used to directly write any code, or this README, and was purely used for the purposes of researching NASM syntax / suggesting good colour tones of the window whilst I got to grips with Assembly.

## Getting Started
Please see below for steps on how to start running this program.

### Minimum Hardware Requirements
- CPU must be 3rd-gen Intel CPU/AMD Zen 1 architecture or newer
- Must be running Windows 10 or newer (it probably work on older windows too, idk havent tested before)

### Prerequisites
- If running the .exe file directly, there are no prerequisites.
- If building from source, you will need to have both `nasm` and `MinGW-w64-GCC` installed.

If you are choosing to build from source, I recommend using `msys2`, the link to install is [here](https://www.msys2.org).

Once you have installed `msys2`, open the Windows Search Bar, type in `msys2 ucrt64`, and open the program. The UCRT64 environment should launch.

![An image of the MSYS2-UCRT64 environment.](./msys2-environment.png)

Type in the following commands to install the latest versions of `nasm` and `MinGW-w64-GCC`.
```bash
pacman -Syu
pacman -S mingw-w64-ucrt-x86_64-gcc
pacman -S nasm
```

Verify that they have installed correctly using the following commands:
```console
$ nasm --version
NASM version 3.02 compiled on Sep 18 2026
$ gcc --version
gcc.exe (Rev7, Built by MSYS2 project) 16.2.0
Copyright (C) 2026 Free Software Foundation, Inc.
This is free software; see the source for copying conditions.  There is NO
warranty; not even for MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
```

### Installation
Once you have the required packages installed, navigate to the project folder on the command line and run the following commands:
```bash
nasm -f win64 index.asm -o index.obj
gcc index.obj -o minesweeper.exe
```
A `minesweeper.exe` file should appear in your project folder.

### Usage
Run the program normally by double clicking the `minesweeper.exe` executable or running the following command:
```bash
./minesweeper.exe
```

Alternatively, you may run the `build.bat` file which compiles and runs the program for you.

If you would like a different-sized board to play on, edit line 26 of `index.asm` (hence, to do this you will need to build from source):
```nasm
board_size equ [ROW_SIZE]
```

Recompile as normal.

![An image of the minesweeper window gameplay.](./gameplay.png)

## Features
The aim of this project was to emulate the classic Minesweeper game inside a window, including:
- display of a board using distinctive squares
- zero-cascading of squares
- showing different numbers and colours to depict the number of mines neighbouring each cell
- flagging of squares to mark mines
- the game ending if a mine is hit
- flood-filling of flags upon win if there are still flags available
- stopwatch and flag remaining counter

## Shortcomings
Some parts of the program may be a little unpolished, including:
- I didn't add chording :(
- Bombs and flags are simply letters, I haven't found time to make icons for them
- Clicking down on a square doesn't change its texture until you release the mouse button.