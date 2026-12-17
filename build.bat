@echo off
chcp 65001 >nul

nasm -f win64 index.asm -o index.obj
gcc index.obj -o index.exe -lgdi32

echo Compilation succeeded
index.exe
pause
del index.obj 2>nul
del index.exe 2>nul