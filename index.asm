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
extern CreateFontA
extern SelectObject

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
    font db "Dubai", 0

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
    hfont resq 1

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
        push rbp ; object handle
        push rsi ; previous font handle
        mov r12, rcx
        mov r13d, edx
        mov r14, r8
        mov r15, r9

        sub rsp, 112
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

            ; call draw rectangle
            mov ecx, 350
            mov edx, 350
            mov r8d, 300
            mov r9d, 300
            mov qword [rsp + 32], 0x0021211f
            mov [rsp + 40], rbx
            call draw_rectangle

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

                ; custom font
                mov ecx, 48 ; height (0 = default)
                mov edx, 0 ; width (0 = default)
                mov r8d, 0 ; escapement
                mov r9d, 0 ; orientation
                mov [rsp + 32], 0 ; font weight
                mov [rsp + 40], 0 ; italics
                mov [rsp + 48], 0 ; underlined
                mov [rsp + 56], 0 ; strikethrough
                mov [rsp + 64], 1 ; character set (1 = default)
                mov [rsp + 72], 0 ; how the os should select the font (0 = default)
                mov [rsp + 80], 0 ; what the os should do if the text is clipped by its text box
                mov [rsp + 88], 5 ; what quality to use (best = 5, default = 0)
                mov [rsp + 96], 0x0 | 0x30 ; the spacing and style of font used (roman/swiss/modern/script)
                lea rax, [font]
                mov [rsp + 104], rax ; font name
                call CreateFontA
                mov rbp, rax

                mov rcx, rbx
                mov rdx, rbp
                call SelectObject
                mov rsi, rax

                mov rcx, rbx
                lea rdx, [window_name] ; string to draw
                mov r8d, -1
                lea r9, [rectstruct]
                mov dword [rsp + 32], 0x1 | 0x4 | 0x20
                call DrawTextA

                mov rcx, rbx
                mov rdx, rsi
                call SelectObject

                mov rcx, rbp
                call DeleteObject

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
            add rsp, 112
            pop rsi
            pop rbp
            pop rbx
            pop r15
            pop r14
            pop r13
            pop r12
            ret

    ; procedure - draws a rectangle
    ; ecx - top left x
    ; edx - top right y
    ; r8d - length
    ; r9d - height
    ; rsp + 32 - colour 0x00BBGGRR
    ; rsp + 40 - device content handle
    draw_rectangle:
        ; set the rectangle coordinates
        ; top left x, top left y, bottom right x, bottom right y
        push r12
        push r13
        push r14
        mov r12, [rsp + 64]
        mov r13, [rsp + 72]
        sub rsp, 40

        add r8d, ecx
        add r9d, edx
        lea rax, [rectstruct]
        mov dword [rax], ecx
        mov dword [rax + 4], edx
        mov dword [rax + 8], r8d
        mov dword [rax + 12], r9d

        ; set the colour
        mov rcx, r12
        call CreateSolidBrush
        mov r14, rax

        mov rcx, r13
        lea rdx, [rectstruct]
        mov r8, r14
        call FillRect

        mov rcx, r14
        call DeleteObject
        add rsp, 40
        pop r14
        pop r13
        pop r12
        ret