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
    COLOR_WINDOW equ 5
    lpszMenuName equ 0
    lpszClassName db "main", 0
    hIconSm equ 0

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
        call initialise_hInstance
        call initialise_hCursor
        call initialise_hbrBackground
        call create_window_class
        ret
    
    ; procedure - gets the handle of an instance
    initialise_hInstance:
        mov rcx, 0
        call GetModuleHandleA
        mov [hInstance], rax
        ret
    
    ; procedure - sets the cursor of a window class to the normal arrow
    initialise_hCursor:
        mov rcx, 0
        mov rdx, 0

        mov rcx, 0
        mov rdx, IDC_ARROW
        call LoadCursorA

        mov qword [hCursor], rax
        ret
    
    ; procedure - sets the background colour of a window class
    initialise_hbrBackground:
        mov qword [hbrBackground], COLOR_WINDOW + 1
        ret

    ; procedure - creates a window class with fields populated by constants defined earlier
    create_window_class:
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
        lea rax, [hCursor]
        mov qword [window_class + 40], rax
        lea rax, [hbrBackground]
        mov qword [window_class + 48], rax
        mov qword [window_class + 56], lpszMenuName
        mov qword [window_class + 64], lpszClassName
        mov qword [window_class + 72], hIconSm

        lea rcx, [window_class]
        call RegisterClassExA
        ret
    
    create_window:

    
    WndProc:
        ret