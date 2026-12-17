; future: add an icon lol (hicon to go)

default rel
extern RegisterClassExA
extern CreateWindowExA
extern GetModuleHandleA
extern LoadCursorA

section .data
    cbSize equ 80
    WS_OVERLAPPEDWINDOW equ 0x00CF0000
    style equ 0
    dwExStyle equ 0
    cbClsExtra equ 0
    cbWndExtra equ 0
    hIcon equ 0
    IDC_ARROW equ 32512
    IDC_HAND equ 32651
    COLOR_WINDOW equ 5
    lpszClassName db "main", 0
    lpWindowName db "Minesweeper by Chen", 0
    hIconSm equ 0
    CW_USEDEFAULT equ 0x80000000
    nWidth equ 500
    nHeight equ 500

section .bss
    window_class resb 80
    hInstance resq 1
    hCursor resq 1
    hbrBackground resq 1

section .text
    global main

    main:
        sub rsp, 40
        call initialise
        call create_window
        add rsp, 40
        ret

    ; procedure - wrapper for all initialisation subroutines
    initialise:
        sub rsp, 40
        call initialise_hInstance
        call initialise_hCursor
        call initialise_hbrBackground
        call create_window
        add rsp, 40
        ret
    
    ; procedure - gets the handle of an instance
    initialise_hInstance:
        sub rsp, 40
        mov rcx, 0
        call GetModuleHandleA
        mov [hInstance], rax
        add rsp, 40
        ret
    
    ; procedure - sets the cursor of a window class to the normal arrow
    initialise_hCursor:
        sub rsp, 40
        mov rcx, 0
        mov rdx, 0

        mov rcx, 0
        mov rdx, IDC_ARROW
        call LoadCursorA

        mov qword [hCursor], rax
        add rsp, 40
        ret
    
    ; procedure - sets the background colour of a window class
    initialise_hbrBackground:
        mov qword [hbrBackground], COLOR_WINDOW + 1
        ret

    ; procedure - creates a window class with fields populated by constants defined earlier
    create_window_class:
        sub rsp, 40
        mov rax, 0
        mov dword [window_class], cbSize
        mov dword [window_class + 4], style
        lea rax, [WndProc]
        mov qword [window_class + 8], rax
        mov dword [window_class + 16], cbClsExtra
        mov dword [window_class + 20], cbWndExtra
        mov rax, [hInstance]
        mov qword [window_class + 24], rax
        mov qword [window_class + 32], hIcon
        mov rax, [hCursor]
        mov qword [window_class + 40], rax
        mov rax, [hbrBackground]
        mov qword [window_class + 48], rax
        mov qword [window_class + 56], 0
        lea rax, [lpszClassName]
        mov qword [window_class + 64], rax
        mov qword [window_class + 72], hIconSm

        lea rcx, [window_class]
        call RegisterClassExA
        add rsp, 40
        ret
    
    ; procedure - creates a 
    ; rcx = parent window handle
    ; rdx = width in px
    ; r8 = height in px
    create_window_function:
        sub rsp, 104
        mov [rsp + 64], rcx
        mov [rsp + 48], rdx
        mov [rsp + 56], r8
        mov ecx, 0
        mov rdx, 0
        mov r8, 0
        mov r9d, 0
        mov ecx, dwExStyle
        lea rdx, [lpszClassName]
        lea r8, [lpWindowName]
        mov r9d, WS_OVERLAPPEDWINDOW
        mov [rsp + 32], CW_USEDEFAULT
        mov [rsp + 40], CW_USEDEFAULT
        mov [rsp + 72], 0
        mov rax, [hInstance]
        mov [rsp + 80], rax
        mov [rsp + 88], 0

        call CreateWindowExA
        add rsp, 104
        ret
    
    create_window:
        sub rsp, 40
        call create_window_class

        mov rcx, 0
        mov rdx, 500
        mov r8, 500
        call create_window_function
        add rsp, 40
        ret
    
    WndProc:
        ret