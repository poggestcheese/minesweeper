@echo off
chcp 65001 >nul

nasm -f win64 index.asm -o index.obj
gcc index.obj -o minesweeper.exe -lgdi32

echo Compilation succeeded
minesweeper.exe
del index.obj 2>nul
del minesweeper.exe 2>nul