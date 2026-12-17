; future: add an icon lol (hicon to go)

default rel
extern RegisterClassExA
extern CreateWindowExA
extern GetModuleHandleA
extern LoadCursorA
extern ShowWindow
extern GetMessageA
extern TranslateMessage
extern DispatchMessageA
extern Sleep
extern DefWindowProcA
extern PostQuitMessage
extern ExitProcess
extern BeginPaint
extern EndPaint
extern FillRect
extern CreateSolidBrush
extern DeleteObject
extern SetTextColor
extern SetBkMode
extern SetBkColor
extern DrawTextA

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
    hIconSm equ 0
    CW_USEDEFAULT equ 0x80000000
    nWidth equ 500
    nHeight equ 500
    board_size equ 8
    class_name db "main", 0
    window_name db "Minesweeper by Chen", 0

section .bss
    window_class resb 80
    hInstance resq 1
    hCursor resq 1
    hbrBackground resq 1
    main_window_handle resq 1
    msg resq 6
    board resb board_size * board_size
    paintstruct resq 9
    rectstruct resd 4

section .text
    global main

    main:
        sub rsp, 40
        call initialise

        message_loop:
            lea rcx, [msg]
            mov rdx, [main_window_handle]
            mov r8, 0
            mov r9, 0
            call GetMessageA

            cmp eax, 0
            jz exit_program
            cmp eax, -1
            jz exit_program

            lea rcx, [msg]
            call TranslateMessage

            lea rcx, [msg]
            call DispatchMessageA

            jmp message_loop

        exit_program:
            mov rcx, 0
            call ExitProcess
            add rsp, 40
            ret

    ; procedure - wrapper for all initialisation subroutines
    initialise:
        sub rsp, 56
        call initialise_hInstance
        call initialise_hCursor
        call initialise_hbrBackground

        mov rcx, 0
        lea rdx, [class_name]
        lea r8, [window_name]
        mov r9, 1000
        mov rax, 1000
        mov qword [rsp + 32], rax
        lea rax, [WndProc_main]
        mov [rsp + 40], rax
        call create_window
        mov qword [main_window_handle], rax
        mov rcx, rax
        call show_window
        add rsp, 56
        ret
    
    ; procedure - gets the handle of an instance
    initialise_hInstance:
        sub rsp, 40
        mov rcx, 0
        call GetModuleHandleA
        mov qword [hInstance], rax
        add rsp, 40
        ret
    
    ; procedure - sets the cursor of a window class to the normal arrow
    initialise_hCursor:
        sub rsp, 40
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
    ; rcx = wndproc function pointer
    ; rdx = window class name pointer
    create_window_class:
        sub rsp, 40
        mov qword [window_class + 64], rdx
        mov dword [window_class], cbSize
        mov dword [window_class + 4], style
        mov qword [window_class + 8], rcx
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
        mov qword [window_class + 72], hIconSm

        lea rcx, [window_class]
        call RegisterClassExA
        add rsp, 40
        ret
    
    ; function - creates a window using existing window class
    ; rcx = parent window handle
    ; rdx = pointer to window class name
    ; r8 = pointer to window name
    ; r9 = width in px
    ; rsp + 32 = height in px
    ; returns window handle in rax
    create_window_function:
        mov rax, [rsp + 40]
        sub rsp, 104

        mov [rsp + 56], rax
        mov [rsp + 64], rcx
        mov [rsp + 48], r9

        mov ecx, dwExStyle
        mov r9d, WS_OVERLAPPEDWINDOW
        mov dword [rsp + 32], CW_USEDEFAULT
        mov dword [rsp + 40], CW_USEDEFAULT
        mov qword [rsp + 72], 0
        mov rax, [hInstance]
        mov [rsp + 80], rax
        mov [rsp + 88], 0

        call CreateWindowExA
        add rsp, 104
        ret
    
    ; function - acts as a wrapper when creating windows
    ; rcx = parent window handle
    ; rdx = pointer to window class name
    ; r8 = pointer to window name
    ; r9 = width in px
    ; rsp + 32 = height in px
    ; rsp + 40 = wndproc function pointer
    ; returns window handle in rax
    create_window:
        push rbx
        push r12
        push r13
        push r14
        push r15
        push rbp
        mov rbx, rcx
        mov r15, rdx
        mov rbp, r8
        mov r12, r9
        mov r13, [rsp + 88]
        mov r14, [rsp + 96]
        sub rsp, 56

        mov rcx, r14
        mov rdx, r15
        call create_window_class

        mov rcx, rbx
        mov rdx, r15
        mov r8, rbp
        mov r9, r12
        mov [rsp + 32], r13
        call create_window_function

        add rsp, 56
        pop rbp
        pop r15
        pop r14
        pop r13
        pop r12
        pop rbx
        ret
    
    ; procedure - shows a window using its handle
    ; rcx = window handle
    show_window:
        sub rsp, 40
        mov rdx, 1
        call ShowWindow
        add rsp, 40
        ret
    
    ; procedure - handles messages sent to the window e.g. clicks
    ; rcx = window handle
    ; rdx = message id (what is it? mouse click? etc)
    ; r8 = message wparam
    ; r9 = message lparam
    WndProc_main:
        push r12
        push r13
        push r14
        push r15
        push rbx ; device content handle
        push rbp ; brush handle
        mov r12, rcx
        mov r13d, edx
        mov r14, r8
        mov r15, r9

        sub rsp, 40
        cmp edx, 0x0002
        jz WM_DESTROY
        cmp edx, 0x000f
        jz WM_PAINT
        cmp edx, 0x0201
        jz WM_LBUTTONDOWN
        cmp edx, 0x0205
        jz WM_LBUTTONUP
        cmp edx, 0x0207
        jz WM_MBUTTONDOWN
        call DefWindowProcA
        jmp end_wndproc_main

        WM_DESTROY:
            mov ecx, 0
            call PostQuitMessage
            jmp end_wndproc_main
        
        WM_PAINT:
            mov rcx, r12
            lea rdx, [paintstruct]
            call BeginPaint
            mov rbx, rax

            draw_rectangle:
                ; set the rectangle coordinates
                ; top left x, top left y, bottom right x, bottom right y
                lea rax, [rectstruct]
                mov dword [rax], 100
                mov dword [rax + 4], 100
                mov dword [rax + 8], 900
                mov dword [rax + 12], 900

                ; set the colour
                mov rcx, 0x0021211f ; 0x00BBGGRR, why the heck is it rgb backward idk
                call CreateSolidBrush
                mov rbp, rax

                mov rcx, rbx
                lea rdx, [rectstruct]
                mov r8, rbp
                call FillRect

                mov rcx, rbp
                call DeleteObject

            print_text:
                ; settextcolor
                ; setbkmode
                ; setbkcolor (only if setting text bg colour)
                ; drawtexta

                mov rcx, rbx
                mov rdx, 0x003dd5f5
                call SetTextColor
                
                mov rcx, rbx
                mov rdx, 1
                call SetBkMode

                lea rax, [rectstruct]
                mov dword [rax], 350
                mov dword [rax + 4], 350
                mov dword [rax + 8], 650
                mov dword [rax + 12], 650

                mov rcx, rbx
                lea rdx, [window_name]
                mov r8d, -1
                lea r9, [rectstruct]
                mov dword [rsp + 32], 0x1 | 0x4 | 0x20
                call DrawTextA

            mov rcx, r12
            lea rdx, [paintstruct]
            call EndPaint

            jmp end_wndproc_main
        
        WM_LBUTTONDOWN:
            ; add the pressed button effect
            jmp end_wndproc_main
        
        WM_LBUTTONUP:
            ; reveal the square
            jmp end_wndproc_main
        
        WM_MBUTTONDOWN:
            ; chording
            jmp end_wndproc_main
        
        end_wndproc_main:
            add rsp, 40
            pop rbp
            pop rbx
            pop r15
            pop r14
            pop r13
            pop r12
            ret