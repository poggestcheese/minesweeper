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
extern AdjustWindowRectEx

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
    board_size equ 8
    class_name db "main", 0
    window_name db "Minesweeper by Chen", 0
    font db "Segoe UI", 0
    mine_density equ 15 ; 0-100
    one db "1", 0
    two db "2", 0
    three db "3", 0
    four db "4", 0
    five db "5", 0
    six db "6", 0
    seven db "7", 0
    eight db "8", 0
    bomb db "B", 0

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
    bomb_pointers resq board_size * board_size * mine_density / 100 ; offsets from start of board of where bombs are
    bomb_nextfree resq 1 ; offset of bomb_pointers where there is another free space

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
        mov qword [bomb_nextfree], 0

        call initialise_hInstance
        call initialise_hCursor
        call initialise_hbrBackground
        call initialise_board

        mov rcx, 0
        lea rdx, [class_name]
        lea r8, [window_name]
        mov r9d, board_size * 32
        mov eax, board_size * 32
        mov dword [rsp + 32], eax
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
    
    ; procedure - sets up the board
    initialise_board:
        sub rsp, 40
        call place_mines
        call calc_adjacents
        add rsp, 40
        ret
    
    ; procedure - calculates the numbers around the bombs
    calc_adjacents:
        ; go through each number in the bomb_pointers buffer
        ; check if bomb position is on a wall or corner:
        ; move bomb position value to rcx
        ; if rcx mod board_size == 0 its on left wall
        ; if rcx mod board_size == board_size - 1 its on right wall
        ; if rcx < board_size its on top wall
        ; if rcx >= board_size * board_size - board_size its on bottom wall
        ; put all wall check results into r12 (left), r13 (right), r14 (top), r15 (bottom)
        ; if r12 and r14 are 1, top left corner, r13 and r14 top right etc, break into corner-specific functions
        ; check if any of the results are 1, if so break into a wall-specific function
        ; increment all the squares it touches by 1 in the board buffer

        push rbx ; current position in buffer
        push rbp ; start of buffer
        push r12 ; left check
        push r13 ; right check
        push r14 ; top check
        push r15 ; bottom check
        sub rsp, 40

        lea rbp, [bomb_pointers]
        lea rbx, [bomb_pointers]
        check_bomb_pointer:
            mov rcx, [bomb_nextfree]
            add rcx, rbp
            cmp rbx, rcx
            jz end_adjacent_calculations

            mov rcx, [rbx]
            call check_if_bomb_is_on_left_wall
            mov r12, rax
            mov rcx, [rbx]
            call check_if_bomb_is_on_right_wall
            mov r13, rax
            mov rcx, [rbx]
            call check_if_bomb_is_on_top_wall
            mov r14, rax
            mov rcx, [rbx]
            call check_if_bomb_is_on_bottom_wall
            mov r15, rax

            mov rax, r14
            and rax, r12
            cmp rax, 1
            jz calculate_top_left_corner
            mov rax, r14
            and rax, r13
            cmp rax, 1
            jz calculate_top_right_corner
            mov rax, r15
            and rax, r12
            cmp rax, 1
            jz calculate_bottom_left_corner
            mov rax, r15
            and rax, r13
            cmp rax, 1
            jz calculate_bottom_right_corner

            ; calculate walls
            cmp r12, 1
            jz calculate_left_wall
            cmp r13, 1
            jz calculate_right_wall
            cmp r14, 1
            jz calculate_top_wall
            cmp r15, 1
            jz calculate_bottom_wall

            ; calculate central
            jmp calculate_central

        ; function - checks whether bomb is on the left wall
        ; rcx = position
        ; returns 0 (false) or 1 (true) in rax
        check_if_bomb_is_on_left_wall:
            mov rax, rcx
            mov r8, board_size
            xor rdx, rdx
            div r8
            cmp rdx, 0
            jz end_left_wall_bomb_check
            mov rax, 0
            ret
            end_left_wall_bomb_check:
                mov rax, 1
                ret
        
        ; function - checks whether bomb is on the right wall
        ; rcx = position
        ; returns 0 (false) or 1 (true) in rax
        check_if_bomb_is_on_right_wall:
            mov rax, rcx
            mov r8, board_size
            xor rdx, rdx
            div r8
            cmp rdx, board_size - 1
            jz end_right_wall_bomb_check
            mov rax, 0
            ret
            end_right_wall_bomb_check:
                mov rax, 1
                ret
        
        ; function - checks whether bomb is on the top wall
        ; rcx = position
        ; returns 0 (false) or 1 (true) in rax
        check_if_bomb_is_on_top_wall:
            cmp rcx, board_size
            jb end_top_wall_bomb_check
            mov rax, 0
            ret
            end_top_wall_bomb_check:
                mov rax, 1
                ret
            ret
        
        ; function - checks whether bomb is on the bottom wall
        ; rcx = position
        ; returns 0 (false) or 1 (true) in rax
        check_if_bomb_is_on_bottom_wall:
            cmp rcx, board_size * board_size - board_size
            jae end_bottom_wall_bomb_check
            mov rax, 0
            ret
            end_bottom_wall_bomb_check:
                mov rax, 1
                ret
            ret

        calculate_top_left_corner:
            ; increment bottom, bottom right, right
            ; check if the value is 9 beforehand
            increment_bottom_in_top_left_corner:
                mov rax, [rbx] ; get the value at memory location pointed to by rbx (item in bomb_pointers)
                lea rax, [rax + board] ; get the memory location on board (rax og stores an offset)
                mov cl, byte [rax + board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_right_in_top_left_corner
                inc cl
                mov byte [rax + board_size], cl
            
            increment_bottom_right_in_top_left_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_right_in_top_left_corner
                inc cl
                mov byte [rax + board_size + 1], cl
            
            increment_right_in_top_left_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax + 1], cl

            jmp finish_bomb_incrementations
        
        calculate_top_right_corner:
            ; increment bottom, bottom left, left
            ; check if the value is 9 beforehand
            increment_bottom_in_top_right_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_left_in_top_right_corner
                inc cl
                mov byte [rax + board_size], cl
            increment_bottom_left_in_top_right_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_left_in_top_right_corner
                inc cl
                mov byte [rax + board_size - 1], cl
            increment_left_in_top_right_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax - 1], cl
            jmp finish_bomb_incrementations
        
        calculate_bottom_left_corner:
            ; increment top, top right, right
            ; check if the value is 9 beforehand
            increment_top_in_bottom_left_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_right_in_bottom_left_corner
                inc cl
                mov byte [rax - board_size], cl
            increment_top_right_in_bottom_left_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_right_in_bottom_left_corner
                inc cl
                mov byte [rax - board_size + 1], cl
            increment_right_in_bottom_left_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax + 1], cl
            jmp finish_bomb_incrementations
        
        calculate_bottom_right_corner:
            ; increment top, top left, left
            ; check if the value is 9 beforehand
            increment_top_in_bottom_right_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_left_in_bottom_right_corner
                inc cl
                mov byte [rax - board_size], cl
            increment_top_left_in_bottom_right_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_left_in_bottom_right_corner
                inc cl
                mov byte [rax - board_size - 1], cl
            increment_left_in_bottom_right_corner:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax - 1], cl
            jmp finish_bomb_incrementations

        calculate_left_wall:
            ; increment top, top right, right, bottom right, bottom
            ; check if the value is 9 beforehand
            increment_top_in_left_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_right_in_left_wall
                inc cl
                mov byte [rax - board_size], cl
            increment_top_right_in_left_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_right_in_left_wall
                inc cl
                mov byte [rax - board_size + 1], cl
            increment_right_in_left_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_in_left_wall
                inc cl
                mov byte [rax + 1], cl
            increment_bottom_in_left_wall:
                mov rax, [rbx] ; get the value at memory location pointed to by rbx (item in bomb_pointers)
                lea rax, [rax + board] ; get the memory location on board (rax og stores an offset)
                mov cl, byte [rax + board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_right_in_left_wall
                inc cl
                mov byte [rax + board_size], cl
            increment_bottom_right_in_left_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax + board_size + 1], cl
            jmp finish_bomb_incrementations
        
        calculate_right_wall:
            ; increment top, top left, left, bottom left, bottom
            ; check if the value is 9 beforehand
            increment_top_in_right_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_left_in_right_wall
                inc cl
                mov byte [rax - board_size], cl
            increment_top_left_in_right_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_left_in_right_wall
                inc cl
                mov byte [rax - board_size - 1], cl
            increment_left_in_right_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_left_in_right_wall
                inc cl
                mov byte [rax - 1], cl
            increment_bottom_left_in_right_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_in_right_wall
                inc cl
                mov byte [rax + board_size - 1], cl
            increment_bottom_in_right_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax + board_size], cl
            
            jmp finish_bomb_incrementations
        
        calculate_top_wall:
            ; increment left, bottom left, bottom, bottom right, right
            ; check if the value is 9 beforehand
            increment_left_in_top_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_left_in_top_wall
                inc cl
                mov byte [rax - 1], cl
            increment_bottom_left_in_top_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_in_top_wall
                inc cl
                mov byte [rax + board_size - 1], cl
            increment_bottom_in_top_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_right_in_top_wall
                inc cl
                mov byte [rax + board_size], cl
            increment_bottom_right_in_top_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_right_in_top_wall
                inc cl
                mov byte [rax + board_size + 1], cl
            increment_right_in_top_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax + 1], cl
            jmp finish_bomb_incrementations

        calculate_bottom_wall:
            ; increment left, top left, top, top right, right
            ; check if the value is 9 beforehand
            increment_left_in_bottom_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_left_in_bottom_wall
                inc cl
                mov byte [rax - 1], cl
            increment_top_left_in_bottom_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_in_bottom_wall
                inc cl
                mov byte [rax - board_size - 1], cl
            increment_top_in_bottom_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_right_in_bottom_wall
                inc cl
                mov byte [rax - board_size], cl
            increment_top_right_in_bottom_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_right_in_bottom_wall
                inc cl
                mov byte [rax - board_size + 1], cl
            increment_right_in_bottom_wall:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax + 1], cl
            jmp finish_bomb_incrementations
        
        calculate_central:
            ; increment top left, top, top right, right, bottom right, bottom, bottom left, left
            ; check if the value is 9 beforehand
            increment_top_left_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_in_central
                inc cl
                mov byte [rax - board_size - 1], cl
            increment_top_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_top_right_in_central
                inc cl
                mov byte [rax - board_size], cl
            increment_top_right_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_right_in_central
                inc cl
                mov byte [rax - board_size + 1], cl
            increment_right_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_right_in_central
                inc cl
                mov byte [rax + 1], cl
            increment_bottom_right_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size + 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_in_central
                inc cl
                mov byte [rax + board_size + 1], cl
            increment_bottom_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, byte [rax + board_size]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_bottom_left_in_central
                inc cl
                mov byte [rax + board_size], cl
            increment_bottom_left_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax + board_size - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz increment_left_in_central
                inc cl
                mov byte [rax + board_size - 1], cl
            increment_left_in_central:
                mov rax, [rbx]
                lea rax, [rax + board]
                mov cl, [rax - 1]
                cmp cl, 9 ; if it is, skip to doing bottom right
                jz finish_bomb_incrementations
                inc cl
                mov byte [rax - 1], cl
            jmp finish_bomb_incrementations
        
        finish_bomb_incrementations:
            add rbx, 8
            jmp check_bomb_pointer

        end_adjacent_calculations:
            add rsp, 40
            pop r15
            pop r14
            pop r13
            pop r12
            pop rbp
            pop rbx
            ret

        ; consider making more efficient, perhaps a wrapper function that has all the incrementations and that the individual functions redirect to different points in, in order of clockwise calling
    
    ; procedure - places the mines in random places
    place_mines:
        ; calculate number of mines to place
        ; store mines placed counter in rbx
        ; set upper bound to board_size squared - 1 (max index)
        ; in a loop:
        ; check if counter is equal to number of mines to place
        ; generate number between 0 and upper bound
        ; check if there is a bomb already there
        ; if so reroll without incrementing counter
        ; place bomb there
        ; append to bomb_pointers
        ; increment counter
        push rbx ; mines placed
        push rbp ; mines to place
        push rsi ; maximum memory offset from board
        sub rsp, 32

        mov rbx, 0
        mov rsi, board_size * board_size
        dec rsi
        mov rax, rsi
        mov rcx, mine_density
        mul rcx
        xor rdx, rdx
        mov rcx, 100
        div rcx
        mov rbp, rax

        place_mine:
            cmp rbx, rbp
            jz end_mine_placing
            mov rcx, 0
            mov rdx, rsi
            call randint
            movzx rcx, byte [board + rax]
            cmp rcx, 9 ; 9 is a bomb
            jz place_mine
            mov byte [board + rax], 9
            lea rcx, [bomb_pointers]
            add rcx, [bomb_nextfree]
            mov [rcx], rax
            mov rcx, [bomb_nextfree]
            add rcx, 8
            mov qword [bomb_nextfree], rcx
            inc rbx
            jmp place_mine

        end_mine_placing:
            add rsp, 32
            pop rsi
            pop rbp
            pop rbx
            ret

    ; function - get a random integer within specified range
    ; rcx - lower bound
    ; rdx - upper bound
    ; returns random int in rax
    randint:
        ; save params
        ; generate random 64-bit number
        ; find difference between range (inclusive)
        ; use that as divisor and perform mod
        ; add back the lower bound
        push r12
        push r13
        mov r12, rcx
        mov r13, rdx
        generate_number:
            rdrand rax
            jnc generate_number
        xor rdx, rdx
        sub r13, r12
        inc r13
        div r13
        mov rax, rdx
        add rax, r12
        pop r13
        pop r12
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
    ; r9d = width in px
    ; rsp + 32 = height in px
    ; returns window handle in rax
    create_window_function:
        mov eax, [rsp + 40]
        sub rsp, 104

        mov [rsp + 56], eax
        mov [rsp + 64], rcx
        mov [rsp + 48], r9d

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
    ; r9d = width in px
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
        mov r12d, r9d
        mov r13d, [rsp + 88]
        mov r14, [rsp + 96]
        sub rsp, 56

        mov rcx, r14
        mov rdx, r15
        call create_window_class

        mov dword [rectstruct], 0
        mov dword [rectstruct + 4], 0
        mov dword [rectstruct + 8], r12d
        mov dword [rectstruct + 12], r13d
        lea rcx, [rectstruct]
        mov edx, WS_OVERLAPPEDWINDOW
        mov r8d, 0
        mov r9d, 0
        call AdjustWindowRectEx

        mov r12d, dword [rectstruct + 8]
        mov eax, dword [rectstruct]
        sub r12d, eax

        mov r13d, dword [rectstruct + 12]
        mov eax, dword [rectstruct + 4]
        sub r13d, eax

        mov rcx, rbx
        mov rdx, r15
        mov r8, rbp
        mov r9d, r12d
        mov [rsp + 32], r13d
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
        mov r12, rcx
        mov r13d, edx
        mov r14, r8
        mov r15, r9

        sub rsp, 64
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

            mov rcx, rbx
            call render_board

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
            add rsp, 64
            pop rbx
            pop r15
            pop r14
            pop r13
            pop r12
            ret

    ; procedure - draws the minesweeper board based on the board variable
    ; rcx = hdc
    render_board:
        ; go through each element in board in a loop
        ; check if number mod board_size == board_size - 1
        ; if not, pass the coords from previous call with x offsetted by 10 or sm
        ; if it is, reset x and increase y by 10 or sm
        ; call draw_board_square
        push rbx ; current square to render
        push rbp ; hdc
        push r12 ; next x
        push r13 ; next y
        lea rbx, [board]
        mov rbp, rcx
        mov r12d, 0
        mov r13d, 0
        sub rsp, 40

        render_loop:
            lea rax, [board]
            add rax, board_size * board_size
            cmp rax, rbx
            jz end_render
            mov cl, byte [rbx]
            mov edx, r12d
            mov r8d, r13d
            mov r9, rbp
            call draw_board_square
            inc rbx

            mov rax, rbx
            lea rcx, [board]
            sub rax, rcx
            xor rdx, rdx
            mov rcx, board_size
            div rcx
            cmp rdx, 0
            jnz end
            mov r12d, -32
            add r13d, 32

            end:
                add r12d, 32
                jmp render_loop
            
        
        end_render:
            add rsp, 40
            pop r13
            pop r12
            pop rbp
            pop rbx
            ret
    
    ; procedure - draws a square on part of a minesweeper board
    ; cl = number (pass 0 for unexposed)
    ; edx = top left x coordinate
    ; r8d = top right y coordinate
    ; r9 = hdc
    draw_board_square:
        push r12 ; number
        push r13 ; x
        push r14 ; y
        push r15 ; hdc
        sub rsp, 72

        mov r12b, cl
        mov r13d, edx
        mov r14d, r8d
        mov r15, r9

        mov ecx, r13d
        mov edx, r14d
        mov r8d, 32
        mov r9d, 32
        mov qword [rsp + 32], 0x00dbd5d1
        mov [rsp + 40], r15
        call draw_rectangle

        inc r13d
        inc r14d
        mov ecx, r13d
        mov edx, r14d
        mov r8d, 30
        mov r9d, 30
        mov qword [rsp + 32], 0x00ebe7e5
        mov [rsp + 40], r15
        call draw_rectangle

        ; now draw the text in this
        ; check its number and change its colour accordingly
        ; if number is 0 then skip to end
        ; if number is 9 then render a bomb
        cmp r12b, 9
        jz number_bomb
        cmp r12b, 8
        jz number_eight
        cmp r12b, 7
        jz number_seven
        cmp r12b, 6
        jz number_six
        cmp r12b, 5
        jz number_five
        cmp r12b, 4
        jz number_four
        cmp r12b, 3
        jz number_three
        cmp r12b, 2
        jz number_two
        cmp r12b, 1
        jz number_one
        cmp r12b, 0
        jz end_square_render

        end_square_render:
            add rsp, 72
            pop r15
            pop r14
            pop r13
            pop r12
            ret
        
        ; procedure - draws the number
        ; rcx = string pointer
        ; rdx = colour
        draw_number:
            mov [rsp + 48], rcx
            mov [rsp + 32], rdx
            mov ecx, r13d
            mov edx, r14d
            mov r8d, 30
            mov r9d, 30
            mov [rsp + 40], r15
            mov dword [rsp + 56], 30
            mov dword [rsp + 64], 700
            call display_text
            jmp end_square_render

        number_one:
            lea rcx, [one]
            mov rdx, 0x008a3a1e
            jmp draw_number
        number_two:
            lea rcx, [two]
            mov rdx, 0x00346516
            jmp draw_number
        number_three:
            lea rcx, [three]
            mov rdx, 0x001c1cb9
            jmp draw_number
        number_four:
            lea rcx, [four]
            mov rdx, 0x008a3a1e
            jmp draw_number
        number_five:
            lea rcx, [five]
            mov rdx, 0x00371388
            jmp draw_number
        number_six:
            lea rcx, [six]
            mov rdx, 0x006e760f
            jmp draw_number
        number_seven:
            lea rcx, [seven]
            mov rdx, 0x00ce227e
            jmp draw_number
        number_eight:
            lea rcx, [eight]
            mov rdx, 0x00000000
            jmp draw_number
        number_bomb:
            lea rcx, [bomb]
            mov rdx, 0x00000000
            jmp draw_number

    ; procedure - draws a rectangle
    ; ecx - top left x
    ; edx - top left y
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
        sub rsp, 32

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
        add rsp, 32
        pop r14
        pop r13
        pop r12
        ret
    
    ; procedure - displays some text in a text box
    ; ecx - text box top left x
    ; edx - text box top left y
    ; r8d - text box length
    ; r9d - text box height
    ; rsp + 32 - text colour
    ; rsp + 40 - device content handle
    ; rsp + 48 - pointer to string, must be null-terminated
    ; rsp + 56 - font size
    ; rsp + 64 - font weight
    display_text:
        ; settextcolor
        ; setbkmode
        ; drawtexta

        push rbx ; top left x, later the font handle
        push r12 ; top left y, later stores previously selected object handle
        push r13 ; length
        push r14 ; height
        push r15 ; colour
        push rsi ; hdc
        push rdi ; string
        push rbp ; font size
        mov ebx, ecx
        mov r12d, edx
        mov r13d, r8d
        mov r14d, r9d
        mov r15, [rsp + 104]
        mov rsi, [rsp + 112]
        mov rdi, [rsp + 120]
        mov ebp, [rsp + 128]
        sub rsp, 120

        mov rcx, rsi
        mov edx, r15d
        call SetTextColor
                
        mov rcx, rsi
        mov rdx, 1
        call SetBkMode

        lea rax, [rectstruct]
        mov dword [rax], ebx
        mov dword [rax + 4], r12d
        mov ecx, ebx
        add ecx, r13d
        mov dword [rax + 8], ecx
        mov ecx, r12d
        add ecx, r14d
        mov dword [rax + 12], ecx

        ; custom font
        mov ecx, ebp ; height (0 = default) ebp
        mov edx, 0 ; width (0 = default)
        mov r8d, 0 ; escapement
        mov r9d, 0 ; orientation
        mov eax, [rsp + 256]
        mov dword [rsp + 32], eax ; font weight
        mov dword [rsp + 40], 0 ; italics
        mov dword [rsp + 48], 0 ; underlined
        mov dword [rsp + 56], 0 ; strikethrough
        mov dword [rsp + 64], 1 ; character set (1 = default)
        mov dword [rsp + 72], 0 ; how the os should select the font (0 = default)
        mov dword [rsp + 80], 0 ; what the os should do if the text is clipped by its text box
        mov dword [rsp + 88], 5 ; what quality to use (best = 5, default = 0)
        mov dword [rsp + 96], 0x0 | 0x20 ; the spacing and style of font used (roman/swiss/modern/script)
        lea rax, [font]
        mov qword [rsp + 104], rax ; font name
        call CreateFontA
        mov rbx, rax

        mov rcx, rsi
        mov rdx, rbx
        call SelectObject
        mov r12, rax

        mov rcx, rsi
        mov rdx, rdi ; string to draw
        mov r8d, -1
        lea r9, [rectstruct]
        mov dword [rsp + 32], 0x1 | 0x4 | 0x20
        call DrawTextA

        mov rcx, rsi
        mov rdx, r12
        call SelectObject

        mov rcx, rbx
        call DeleteObject

        add rsp, 120
        pop rbp
        pop rdi
        pop rsi
        pop r15
        pop r14
        pop r13
        pop r12
        pop rbx
        ret