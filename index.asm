default rel
extern RegisterClassExA
extern CreateWindowExA
extern GetModuleHandleA
extern LoadCursorA

section .data
    cbSize equ 80
    style equ 0
    cbClsExtra equ 0
    cbWndExtra equ 0
    hIcon equ 0
    IDC_ARROW equ 32512
    IDC_HAND equ 32651

section .bss
    window_class resb 80
    hInstance resq 1
    hCursor resq 1

section .text
    global main

    main:
        sub rsp, 40
        call initialise
        call create_window

    initialise:
        call initialise_hInstance
        call initialise_hCursor
    
    initialise_hInstance:
        mov rcx, 0
        call GetModuleHandleA
        mov [hInstance], rax
        ret
    
    initialise_hCursor:
        mov rcx, 0
        mov rdx, 0

        mov rcx, 0
        mov rdx, IDC_ARROW
        call LoadCursorA

        mov qword [hCursor], rax
        ret

    ; procedure - creates a window with fields populated by constants defined earlier
    create_window:
        mov dword [window_class], cbSize
        mov dword [window_class + 4], style
        lea rax, [WndProc]
        mov qword [window_class + 8], rax
        mov dword [window_class + 16], cbClsExtra
        mov dword [window_class + 20], cbWndExtra
        mov qword [window_class + 24], hInstance
        mov qword [window_class + 32], hIcon
        mov qword [window_class + 40], hCursor
        mov qword [window_class + 48], hbrBackground
        mov qword [window_class + 56], lpszMenuName
        mov qword [window_class + 64], lpszClassName
        mov qword [window_class + 72], hIconSm 
        ret
    
    WndProc:
        ret