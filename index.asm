; future:
; add an icon lol (hicon to go)
; chording
; bomb and flag icons
; click down on a square to make it change shading

default rel
extern RegisterClassExA, AdjustWindowRectEx, CreateWindowExA, ShowWindow, LoadCursorA, GetModuleHandleA
extern GetMessageA, TranslateMessage, DispatchMessageA, DefWindowProcA, PostQuitMessage
extern BeginPaint, EndPaint, CreateSolidBrush, SelectObject, DeleteObject, SetTextColor, SetBkMode, SetBkColor, DrawTextA, CreateFontA, FillRect, InvalidateRect
extern SetTimer, KillTimer, Sleep, ExitProcess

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
    board_size equ 8 ; i recommend not setting this above 32 to spare your pc
    class_name db "main", 0
    window_name db "Minesweeper by Chen", 0
    title db "Minesweeper", 0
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
    nine db "9", 0
    bomb db "B", 0
    zero db "", 0
    flag db "F", 0
    ascii_string_length equ 3 ; exclude null terminators
    debug db "670", 0

section .bss
    window_class resb 80
    hInstance resq 1
    hCursor resq 1
    hbrBackground resq 1
    main_window_handle resq 1
    msg resq 6
    board resb board_size * board_size
    visibility_flags resb board_size * board_size
    paintstruct resq 9
    rectstruct resd 4
    hfont resq 1
    bomb_pointers resq board_size * board_size * mine_density / 100 ; offsets from start of board of where bombs are
    bomb_nextfree resq 1 ; offset of bomb_pointers where there is another free space
    flag_pointers resq board_size * board_size * mine_density / 100
    flag_nextfree resq 1
    flags_remaining resb 1
    not_first_press resb 1
    game_over resb 1
    squares_selected resd 1
    ascii_string resb 4
    seconds resq 1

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
        mov byte [flags_remaining], board_size * board_size * mine_density / 100

        call initialise_hInstance
        call initialise_hCursor
        call initialise_hbrBackground
        call initialise_board

        mov rcx, 0
        lea rdx, [class_name]
        lea r8, [window_name]
        mov r9d, board_size * 32
        mov eax, board_size * 32 + 88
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
        sub rsp, 40
        mov ecx, 0x00faebdc
        call CreateSolidBrush
        mov qword [hbrBackground], rax
        add rsp, 40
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
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_bottom
            call increment_bottom_right
            call increment_right
            jmp finish_bomb_incrementations
        
        calculate_top_right_corner:
            ; increment bottom, bottom left, left
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_bottom
            call increment_bottom_left
            call increment_left
            jmp finish_bomb_incrementations
        
        calculate_bottom_left_corner:
            ; increment top, top right, right
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_top
            call increment_top_right
            call increment_right
            jmp finish_bomb_incrementations
        
        calculate_bottom_right_corner:
            ; increment top, top left, left
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_top
            call increment_top_left
            call increment_left
            jmp finish_bomb_incrementations

        calculate_left_wall:
            ; increment top, top right, right, bottom right, bottom
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_top
            call increment_top_right
            call increment_right
            call increment_bottom_right
            call increment_bottom
            jmp finish_bomb_incrementations
        
        calculate_right_wall:
            ; increment top, top left, left, bottom left, bottom
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_top
            call increment_top_left
            call increment_left
            call increment_bottom_left
            call increment_bottom
            jmp finish_bomb_incrementations
        
        calculate_top_wall:
            ; increment left, bottom left, bottom, bottom right, right
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_left
            call increment_bottom_left
            call increment_bottom
            call increment_bottom_right
            call increment_right
            jmp finish_bomb_incrementations

        calculate_bottom_wall:
            ; increment left, top left, top, top right, right
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_left
            call increment_top_left
            call increment_top
            call increment_top_right
            call increment_right
            jmp finish_bomb_incrementations
        
        calculate_central:
            ; increment top left, top, top right, right, bottom right, bottom, bottom left, left
            ; check if the value is 9 beforehand
            mov rax, [rbx]
            lea rax, [rax + board]
            call increment_top
            call increment_top_right
            call increment_right
            call increment_bottom_right
            call increment_bottom
            call increment_bottom_left
            call increment_left
            call increment_top_left
            jmp finish_bomb_incrementations
        
        increment_top:
            mov cl, [rax - board_size]
            cmp cl, 9
            jz end_top_increment
            inc cl
            mov byte [rax - board_size], cl
            end_top_increment:
                ret

        increment_top_right:
            mov cl, [rax - board_size + 1]
            cmp cl, 9
            jz end_top_right_increment
            inc cl
            mov byte [rax - board_size + 1], cl
            end_top_right_increment:
                ret

        increment_right:
            mov cl, [rax + 1]
            cmp cl, 9
            jz end_right_increment
            inc cl
            mov byte [rax + 1], cl
            end_right_increment:
                ret

        increment_bottom_right:
            mov cl, byte [rax + board_size + 1]
            cmp cl, 9
            jz end_bottom_right_increment
            inc cl
            mov byte [rax + board_size + 1], cl
            end_bottom_right_increment:
                ret

        increment_bottom:
            mov cl, byte [rax + board_size]
            cmp cl, 9
            jz end_bottom_increment
            inc cl
            mov byte [rax + board_size], cl
            end_bottom_increment:
                ret

        increment_bottom_left:
            mov cl, [rax + board_size - 1]
            cmp cl, 9
            jz end_bottom_left_increment
            inc cl
            mov byte [rax + board_size - 1], cl
            end_bottom_left_increment:
                ret

        increment_left:
            mov cl, [rax - 1]
            cmp cl, 9
            jz end_left_increment
            inc cl
            mov byte [rax - 1], cl
            end_left_increment:
                ret

        increment_top_left:
            mov cl, [rax - board_size - 1]
            cmp cl, 9
            jz end_top_left_increment
            inc cl
            mov byte [rax - board_size - 1], cl
            end_top_left_increment:
                ret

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
        mov r9d, 0x00CA0000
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
        mov edx, 0x00CA0000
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

    ; procedure - regenerates the map
    regenerate_map:
        sub rsp, 40
        mov rax, 0 ; counter
        lea rcx, [board]
        lea r8, [visibility_flags]
        ; wipe board + bomb_pointers + bomb_nextfree
        wipe_board:
            cmp rax, board_size * board_size
            jz wipe_bomb_pointers
            mov byte [rcx + rax], 0
            mov byte [r8 + rax], 0
            inc rax
            jmp wipe_board
        wipe_bomb_pointers:
            mov rax, 0
            lea rcx, [bomb_pointers]
            mov rdx, [bomb_nextfree]
            wipe_bomb_pointers_loop:
                cmp rax, rdx
                jz exit_wipe_bomb_pointers_loop
                mov qword [rcx + rax], 0
                add rax, 8
                jmp wipe_bomb_pointers_loop
            exit_wipe_bomb_pointers_loop:
                mov qword [bomb_nextfree], 0
                call place_mines
                call calc_adjacents
                add rsp, 40
                ret

    ; procedure - toggles the visibility of a cell
    ; rcx = cell offset
    toggle_visibility:
        lea rax, [visibility_flags]
        add rcx, rax
        mov byte [rcx], 1
        ret
    
    ; function - check if the cell offset is on a wall or corner
    ; rcx = offset
    ; returns a bitmask (TOP|LEFT|RIGHT|BOTTOM), each bit is toggled if it is true
    check_if_cell_on_boundary:
        mov r9, 0
        cmp rcx, board_size
        setb al
        movzx rax, al
        shl rax, 3
        or r9, rax

        cmp rcx, board_size * board_size - board_size
        setae al
        movzx rax, al
        or r9, rax

        xor rdx, rdx
        mov rax, rcx
        mov r8, board_size
        div r8
        cmp rdx, 0

        setz al
        movzx rax, al
        shl rax, 2
        or r9, rax
        cmp rdx, board_size - 1

        setz al
        movzx rax, al
        shl rax, 1
        or r9, rax

        mov rax, r9
        ret

    ; function - checks if the proposed cell offset is valid given a previous cell
    ; rcx = previous cell offset
    ; rdx = new cell offset
    ; returns 0 if invalid, 1 if valid in rax
    check_cell_validity:
        ; if it is negative
        ; if it exceeds or is equal to board_size * board_size
        ; if neighbouring cell offset mod board_size == board_size - 1 and current cell mod board_size == 0 (current cell is on left wall and new is on right)
        ; if neighbouring cell offset mod board_size == 0 and current cell mod board_size == board_size - 1 (current cell is on right wall and new is on left)
        push r15 ; new cell
        push r14 ; old cell
        sub rsp, 40
        mov r14, rcx
        mov r15, rdx

        cmp rdx, 0
        jb invalid
        cmp rdx, board_size * board_size
        jae invalid

        ; check if old cell is on left/right wall
        mov rcx, r14
        call check_if_cell_on_boundary
        mov rdx, rax

        ; check if left wall was toggled, then check right wall
        mov rax, 1
        shl rax, 2
        and rax, rdx
        cmp rax, 4
        jz check_if_new_cell_on_right_wall

        mov rax, 1
        shl rax, 1
        and rax, rdx
        cmp rax, 2
        jz check_if_new_cell_on_left_wall
        jmp valid

        check_if_new_cell_on_right_wall:
            mov rcx, r15
            call check_if_cell_on_boundary
            mov rdx, rax
            
            mov rax, 1
            shl rax, 1
            and rax, rdx
            cmp rax, 2
            jz invalid
            jmp valid
        
        check_if_new_cell_on_left_wall:
            mov rcx, r15
            call check_if_cell_on_boundary
            mov rdx, rax

            mov rax, 1
            shl rax, 2
            and rax, rdx
            cmp rax, 4
            jz invalid
            jmp valid

        valid:
            add rsp, 40
            pop r14
            pop r15
            mov rax, 1
            ret
        invalid:
            add rsp, 40
            pop r14
            pop r15
            mov rax, 0
            ret

    ; procedure - recursively reveals all neighbouring cells if referenced call is a zero
    ; rcx = cell offset relative to board
    zero_cascading:
        ; change all neighboruing cells to be visible if it is a 0
        ; check first if it is 0 AND it isn't already visible
        ; if it isnt continue to the end
        ; calc each neighbouring cell
        ; check invalid squares
        ; if its ok reveal it
        ; call itself on the new square
        ; make sure to check if the square is flagged before revealing

        push rbx
        push r15
        sub rsp, 40
        
        mov rbx, rcx
        call check_if_cell_is_flagged
        mov rcx, rbx
        cmp rax, 1
        jz end_cascading

        lea rax, [visibility_flags]
        add rax, rcx
        mov al, [rax]
        cmp al, 1
        jz end_cascading
        mov rbx, rcx
        call toggle_visibility

        mov ax, [squares_selected]
        inc ax
        mov word [squares_selected], ax
        mov rcx, rbx

        lea rax, [board]
        add rax, rcx
        mov al, [rax]
        cmp al, 0
        jnz end_cascading

        mov rbx, rcx ; cell offset

        cascade_top:
            mov rcx, rbx
            mov rdx, rbx
            sub rdx, board_size
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz cascade_top_right
            mov rcx, r15
            call zero_cascading
        cascade_top_right:
            mov rcx, rbx
            mov rdx, rbx
            sub rdx, board_size
            inc rdx
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz cascade_right
            mov rcx, r15
            call zero_cascading
        cascade_right:
            mov rcx, rbx
            mov rdx, rbx
            inc rdx
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz cascade_bottom_right
            mov rcx, r15
            call zero_cascading
        cascade_bottom_right:
            mov rcx, rbx
            mov rdx, rbx
            add rdx, board_size
            inc rdx
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz cascade_bottom
            mov rcx, r15
            call zero_cascading
        cascade_bottom:
            mov rcx, rbx
            mov rdx, rbx
            add rdx, board_size
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz cascade_bottom_left
            mov rcx, r15
            call zero_cascading
        cascade_bottom_left:
            mov rcx, rbx
            mov rdx, rbx
            add rdx, board_size
            dec rdx
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz cascade_left
            mov rcx, r15
            call zero_cascading
        cascade_left:
            mov rcx, rbx
            mov rdx, rbx
            dec rdx
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz cascade_top_left
            mov rcx, r15
            call zero_cascading
        cascade_top_left:
            mov rcx, rbx
            mov rdx, rbx
            sub rdx, board_size
            dec rdx
            mov r15, rdx
            call check_cell_validity
            cmp rax, 0
            jz end_cascading
            mov rcx, r15
            call zero_cascading

        end_cascading:
            add rsp, 40
            pop r15
            pop rbx
            ret

    ; function - checks if a cell is flagged or not
    ; rcx = cell offset
    ; returns 0 if it isn't, 1 if it is, in rax
    check_if_cell_is_flagged:
        ; go through the flag_pointers
        ; check if an offset matches (linear search)
        mov rax, 0
        mov rdx, 0 ; counter
        lea r8, [flag_pointers]
        check_flag_pointer:
            mov r10, [flag_nextfree]
            cmp r10, rdx
            jz exit_flag_pointer_linear_search
            mov rax, 1
            mov r9, [r8 + rdx] ; offset of a flag
            cmp r9, rcx
            jz exit_flag_pointer_linear_search
            mov rax, 0
            add rdx, 8
            jmp check_flag_pointer
        exit_flag_pointer_linear_search:
            ret

    ; function - fetches the offset of a square from an x and y coordinate
    ; ecx = x coordinate
    ; edx = y coordinate
    ; returns offset in eax
    get_offset_from_coordinates:
        ; x coordinate can be between 0 and 32 * board_size
        ; divide x by 32 to get column number
        ; do the same for y
        ; multiply row number by board_size to get offset of the first square in that row
        ; add column number to this

        push rbx ; column number
        push rbp ; row number
        mov rbx, 0
        mov rbp, 0

        shr ecx, 5
        mov ebx, ecx
        sub edx, 32
        shr edx, 5
        mov ebp, edx
        
        mov eax, ebp
        mov ecx, board_size
        imul ecx
        add eax, ebx

        pop rbp
        pop rbx
        ret

    ; procedure - changes the title to "Game Over!"
    set_game_over:
        mov byte [title], 'G'
        mov byte [title + 1], 'a'
        mov byte [title + 2], 'm'
        mov byte [title + 3], 'e'
        mov byte [title + 4], ' '
        mov byte [title + 5], 'o'
        mov byte [title + 6], 'v'
        mov byte [title + 7], 'e'
        mov byte [title + 8], 'r'
        mov byte [title + 9], '!'
        mov byte [title + 10], 0
        mov byte [title + 11], 0
        ret

    ; procedure - changes the title to "You won!"
    set_you_won:
        mov byte [title], 'Y'
        mov byte [title + 1], 'o'
        mov byte [title + 2], 'u'
        mov byte [title + 3], ' '
        mov byte [title + 4], 'w'
        mov byte [title + 5], 'o'
        mov byte [title + 6], 'n'
        mov byte [title + 7], '!'
        mov byte [title + 8], 0
        mov byte [title + 9], 0
        mov byte [title + 10], 0
        mov byte [title + 11], 0
        ret

    ; procedure - fills the rest of the unfilled cells with flags (after win)
    fill_remaining_flags:
        ; loop through every bomb
        ; check if its in the flag_pointers
        ; if not add it
        push r15
        push r14
        sub rsp, 40
        mov r15, 0 ; counter
        lea r14, [bomb_pointers]
        check_bomb_flagged:
            cmp r15, [bomb_nextfree]
            jz end_fill_flags
            mov rcx, [r14 + r15]
            call check_if_cell_is_flagged
            cmp rax, 1
            jz after_flagged
            lea rax, [flag_pointers]
            mov rcx, [flag_nextfree]
            add rax, rcx
            mov rcx, [r14 + r15]
            mov qword [rax], rcx
            mov rcx, [flag_nextfree]
            add rcx, 8
            mov qword [flag_nextfree], rcx
            dec byte [flags_remaining]
            after_flagged:
                add r15, 8
                jmp check_bomb_flagged
        end_fill_flags:
            add rsp, 40
            pop r14
            pop r15
            ret

    ; procedure - converts a number to ascii and saves to ascii_string variable
    ; rcx = the number to be converted (up to 3 digits long in base 10)
    convert_number_to_ascii:
        ; split into digits
        ; convert to ascii each digit
        ; clear the buffer first
        cmp rcx, 999
        jb continue_conversion
        mov rcx, 999
        continue_conversion:
            mov r11, 0 ; offset from beginning
        lea r8, [ascii_string]
        clear_ascii_buffer:
            cmp r11, ascii_string_length
            jz check_for_zero
            mov byte [r8 + r11], 0
            inc r11
            jmp clear_ascii_buffer

        check_for_zero:
            cmp rcx, 0
            jz set_ascii_zero
        mov rax, rcx
        mov r9, 0
        ascii_division_loop:
            cmp rax, 0
            jz exit_ascii_loop
            mov rcx, 10
            xor rdx, rdx
            div rcx
            ; convert the number in rdx to ascii
            ; then append to the variable
            add rdx, 48
            mov byte [r8 + r9], dl
            inc r9
            mov rcx, r9
            jmp ascii_division_loop
        set_ascii_zero:
            mov byte [r8], 48
            ret
        exit_ascii_loop:
            ; reverse the buffer
            lea r8, [ascii_string]
            mov rax, 0 ; left pointer
            dec rcx
            ascii_buffer_reverse:
                cmp rax, rcx
                jae end_reverse
                mov dl, [r8 + rax]
                mov r9b, [r8 + rcx]
                mov byte [r8 + rax], r9b
                mov byte [r8 + rcx], dl
                inc rax
                dec rcx
                jmp ascii_buffer_reverse
            end_reverse:
                ret

    ; function - finds number of digits of a base 10 number
    ; rcx = the number
    ; returns the number of digits in al
    find_number_of_digits:
        ; repeatedly divide by 10 until dividend is 0
        mov r8b, 1
        cmp rcx, 0
        jz exit_division_loop
        mov r8, 0
        division_loop:
            cmp rax, 0
            jz exit_division_loop
            xor rdx, rdx
            mov rax, rcx
            mov rcx, 10
            div rcx
            mov rcx, rax
            inc r8b
            jmp division_loop
        exit_division_loop:
            mov al, r8b
            ret

    ; procedure - renders the menu at the bottom of the board
    ; rcx = device content handle
    render_bottom_menu:
        push rbx
        push rbp
        sub rsp, 88
        mov rbp, rcx
        mov rcx, board_size * board_size * mine_density / 100
        call find_number_of_digits
        movzx eax, al
        inc eax

        mov ecx, 0
        mov r9d, 32
        mul r9d
        mov edx, board_size * 32 + 44
        mov r8d, eax
        xor r9, r9
        mov r9d, 40
        mov dword [rsp + 32], 0x00dbd5d1
        mov ebx, eax
        mov qword [rsp + 40], rbp
        call draw_rectangle

        mov ecx, 1
        mov edx, board_size * 32 + 45
        sub ebx, 2
        mov r8d, ebx
        xor r9, r9
        mov r9d, 38
        mov dword [rsp + 32], 0x00ebe7e5
        call draw_rectangle

        mov ecx, 1
        mov edx, board_size * 32 + 45
        mov r8d, 32
        mov r9d, 38
        mov dword [rsp + 32], 0x000000ff
        mov [rsp + 40], rbp
        lea rax, [flag]
        mov [rsp + 48], rax
        mov dword [rsp + 56], 32
        mov dword [rsp + 64], 700
        call display_text

        movzx rcx, byte [flags_remaining]
        call convert_number_to_ascii

        mov ecx, 33
        mov edx, board_size * 32 + 45
        sub ebx, 32
        mov r8d, ebx
        mov r9d, 38
        mov dword [rsp + 32], 0x003b291e
        mov [rsp + 40], rbp
        lea rax, [ascii_string]
        mov [rsp + 48], rax
        mov dword [rsp + 56], 32
        mov dword [rsp + 64], 400
        call display_text

        mov ecx, board_size * 32 - 96
        mov edx, board_size * 32 + 44
        mov r8d, 96
        mov r9d, 40
        mov dword [rsp + 32], 0x00dbd5d1
        call draw_rectangle

        mov ecx, board_size * 32 - 95
        mov edx, board_size * 32 + 45
        mov r8d, 94
        mov r9d, 38
        mov dword [rsp + 32], 0x00ebe7e5
        call draw_rectangle

        mov rcx, [seconds]
        call convert_number_to_ascii
        
        mov ecx, board_size * 32 - 95
        mov edx, board_size * 32 + 45
        mov r8d, 94
        mov r9d, 38
        mov dword [rsp + 32], 0x00000000
        mov [rsp + 40], rbp
        lea rax, [ascii_string]
        mov [rsp + 48], rax
        mov [rsp + 56], 32
        mov dword [rsp + 64], 1000
        call display_text

        add rsp, 88
        pop rbp
        pop rbx
        ret

    ; procedure - handles messages sent to the window e.g. clicks
    ; rcx = window handle
    ; rdx = message id (what is it? mouse click? etc)
    ; r8 = message wparam
    ; r9 = message lparam
    WndProc_main:
        push r12 ; window handle
        push r13 ; message id
        push r14 ; wparam
        push r15 ; lparam
        push rbx ; device content handle
        mov r12, rcx
        mov r13d, edx
        mov r14, r8
        mov r15, r9

        sub rsp, 80
        cmp edx, 0x0002
        jz WM_DESTROY
        cmp edx, 0x000f
        jz WM_PAINT
        cmp edx, 0x0201
        jz WM_LBUTTONDOWN
        cmp edx, 0x0202
        jz WM_LBUTTONUP
        cmp edx, 0x0208
        jz WM_MBUTTONUP
        cmp edx, 0x0205
        jz WM_RBUTTONUP
        cmp edx, 0x0113
        jz WM_TIMER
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

            ; title
            mov ecx, 0
            mov edx, 0
            mov r8d, board_size * 32
            mov r9d, 40
            mov dword [rsp + 32], 0x00faebdc
            mov [rsp + 40], rbx
            call draw_rectangle

            mov ecx, 0
            mov edx, 0
            mov r8d, board_size * 32
            mov r9d, 40
            mov dword [rsp + 32], 0x003b291e
            mov [rsp + 40], rbx
            lea rax, [title]
            mov [rsp + 48], rax
            mov [rsp + 56], 32
            mov dword [rsp + 64], 700
            call display_text

            mov rcx, rbx
            call render_bottom_menu

            cmp [squares_selected], board_size * board_size - board_size * board_size * mine_density / 100
            jnz finish_paint
            cmp [game_over], 1
            jz finish_paint

            mov byte [game_over], 1
            call set_you_won
            call fill_remaining_flags

            mov rcx, r12
            mov rdx, 0
            mov r8, 0
            call InvalidateRect     

            finish_paint:
                mov rcx, r12
                lea rdx, [paintstruct]
                call EndPaint

            jmp end_wndproc_main
        
        WM_LBUTTONDOWN:
            ; add the pressed button effect
            ; remove it everywhere else
            jmp end_wndproc_main
        
        WM_LBUTTONUP:
            ; find x and y coordinates of mouse click
            ; map coordinates to a square
            ; reveal the square
            mov al, [game_over]
            cmp al, 1
            jz end_left_button_up

            movsx ecx, r9w ; x coordinate
            mov rax, r9
            shr rax, 16
            movsx edx, eax ; y coordinate
            ; check if x and y are inside the board
            cmp ecx, 0
            jl end_wndproc_main
            cmp ecx, board_size * 32
            jge end_wndproc_main
            cmp edx, 40
            jl end_wndproc_main
            cmp edx, board_size * 32 + 40
            jge end_wndproc_main
            call get_offset_from_coordinates
            ; eax = offset of cell
            mov dword [rsp + 32], eax
            ; get the offset from calling get offset from mouse coordinates
            first_press_check:
                mov eax, dword [rsp + 32]
                cmp [not_first_press], 0
                ; check that the place is pressed is 0, if it isnt redo and check again
                jnz exit_first_press_check

                lea rcx, [board]
                add rcx, rax
                movzx ecx, byte [rcx]
                cmp ecx, 0
                ; regenerate the map if the first press isn't a 0
                jz exit_first_press_check
                call regenerate_map
                jmp first_press_check
            ; change flag
            exit_first_press_check:
                mov rcx, r12
                mov rdx, 67
                mov r8d, 1000
                mov r9, 0
                call SetTimer
                mov byte [not_first_press], 1
            
            ; check if a square is flagged first
            mov rcx, [rsp + 32]
            call check_if_cell_is_flagged
            cmp rax, 1
            jz end_wndproc_main

            mov rcx, [rsp + 32]
            call zero_cascading

            cause_rerender:
                mov rcx, r12
                mov rdx, 0
                mov r8, 0
                call InvalidateRect
                end_left_button_up:
                    jmp end_wndproc_main
        
        WM_MBUTTONUP:
            ; chording
            jmp end_wndproc_main
        
        WM_RBUTTONUP:
            ; flagging
            ; check first its not game over
            ; get the offset from coords
            ; check its not visible already
            ; check if its flagged
            ; if it is then remove offset from flag pointers
            ; else append offset to flag pointers
            ; force repaint
            mov al, [game_over]
            cmp al, 1
            jz end_wndproc_main

            cmp [not_first_press], 0
            jz end_wndproc_main

            movsx ecx, r9w ; x coordinate
            mov rax, r9
            shr rax, 16
            movsx edx, eax ; y coordinate
            ; check if x and y are inside the client area
            cmp ecx, 0
            jl end_wndproc_main
            cmp ecx, board_size * 32
            jge end_wndproc_main
            cmp edx, 40
            jl end_wndproc_main
            cmp edx, board_size * 32 + 40
            jge end_wndproc_main
            call get_offset_from_coordinates
            movzx rax, eax
            mov [rsp + 32], rax ; offset is in rsp + 32

            lea rdx, [visibility_flags]
            add rdx, rax
            mov al, [rdx]
            cmp al, 1
            jz end_wndproc_main

            ; changing board isnt gonna work ahh
            mov rcx, [rsp + 32]
            call check_if_cell_is_flagged
            cmp rax, 0
            jz flag_cell

            ; remove flag here
            mov rax, 0
            lea rcx, [flag_pointers]
            find_flag:
                cmp rax, [flag_nextfree]
                jz force_redraw_after_flagging
                mov rdx, rcx
                add rdx, rax
                mov r8, [rdx]
                cmp r8, [rsp + 32]
                jz delete_flag
                add rax, 8
                jmp find_flag
            
            delete_flag:
                mov qword [rdx], 0
                lea rdx, [flag_pointers]
                ; change to the offset of the element to the right of the deleted flag
                ; shift everything to the right of the deleted flag to the left
                add rax, 8
                inc byte [flags_remaining]
                shift_flag_pointers:
                    ; check if the selected flag pointer offset is equal to the nextfree
                    ; if it is end flag shift
                    ; extract its data
                    ; save its data to the memory location 8 bytes below
                    ; increment counter by 8
                    mov rcx, [flag_nextfree]
                    cmp rax, rcx
                    jae end_flag_shift
                    mov rcx, rax
                    add rcx, rdx
                    mov rcx, [rcx]
                    sub rax, 8
                    mov qword [rax + rdx], rcx
                    add rax, 16
                    jmp shift_flag_pointers
                end_flag_shift:
                    mov rax, [flag_nextfree]
                    sub rax, 8
                    mov qword [flag_nextfree], rax
                    jmp force_redraw_after_flagging

            flag_cell:
                ; check if there is space left in the buffer
                cmp qword [flag_nextfree], board_size * board_size * mine_density / 100 * 8
                jz end_wndproc_main
                lea rax, [flag_pointers]
                mov rcx, [flag_nextfree]
                add rax, rcx
                mov rcx, [rsp + 32]
                mov qword [rax], rcx
                mov rcx, [flag_nextfree]
                add rcx, 8
                mov qword [flag_nextfree], rcx
                dec byte [flags_remaining]
                jmp force_redraw_after_flagging

            force_redraw_after_flagging:
                mov rcx, r12
                mov rdx, 0
                mov r8, 0
                call InvalidateRect
                jmp end_wndproc_main

        WM_TIMER:
            ; check if its game over
            ; if it is kill timer
            ; increment timer seconds
            ; invalidate rect
            cmp [game_over], 1
            jz kill_timer

            inc qword [seconds]

            mov rcx, r12
            mov rdx, 0
            mov r8, 0
            call InvalidateRect
            jmp end_wndproc_main

            kill_timer:
                mov rcx, r12
                mov edx, 67
                call KillTimer
                jmp end_wndproc_main

        end_wndproc_main:
            add rsp, 80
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
        ; check if the number is flagged, set number to 11 if it is
        ; call draw_board_square
        push rbx ; current square to render
        push rbp ; hdc
        push r12 ; next x
        push r13 ; next y
        push r14 ; offset of current square from start of buffer
        lea rbx, [board]
        mov rbp, rcx
        mov r12d, 0
        mov r13d, 40
        mov r14, 0
        sub rsp, 32

        render_loop:
            lea rax, [board]
            add rax, board_size * board_size
            cmp rax, rbx
            jz end_render

            ; passing the args for draw_board_square
            mov cl, byte [rbx]
            mov edx, r12d
            mov r8d, r13d
            mov r9, rbp

            ; checking if square is visible; if it is, call render, if not then change number to zero to render an unexposed zero
            lea rax, [visibility_flags]
            add rax, r14
            mov al, [rax]
            cmp al, 0 ; number in cl is preserved if its visible
            jnz call_render
            ; now check if the (verified to be invisible) square is flagged, if so change number to 11
            mov rcx, r14
            call check_if_cell_is_flagged
            mov cl, byte [rbx]
            mov edx, r12d
            mov r8d, r13d
            mov r9, rbp
            cmp rax, 0
            jnz flagged_cell
            mov cl, 0
            jmp call_render
            flagged_cell:
                mov cl, 11
            call_render:
                ; if it is an exposed zero, change number to 10 to render correctly
                cmp cl, 0
                jnz call_render_finally
                cmp al, 1
                jnz call_render_finally
                mov cl, 10
                call_render_finally:
                    call draw_board_square
            
            ; increment square element and its offset
            inc rbx
            inc r14

            ; newline stuff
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
            add rsp, 32
            pop r14
            pop r13
            pop r12
            pop rbp
            pop rbx
            ret

    ; procedure - draws a square on part of a minesweeper board
    ; cl = number (pass 0 for unexposed 0, 10 for exposed 0, 11 for flag)
    ; edx = top left x coordinate
    ; r8d = top left y coordinate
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

        cmp r12b, 0
        jz hidden_square
        cmp r12b, 11
        jz hidden_square

        mov ecx, r13d
        mov edx, r14d
        mov r8d, 32
        mov r9d, 32
        mov qword [rsp + 32], 0x00afa39c
        mov [rsp + 40], r15
        call draw_rectangle

        inc r13d
        inc r14d
        mov ecx, r13d
        mov edx, r14d
        mov r8d, 30
        mov r9d, 30
        mov qword [rsp + 32], 0x00dbd5d1
        mov [rsp + 40], r15
        call draw_rectangle

        ; now draw the text in this
        ; check its number and change its colour accordingly
        ; if number is 0 then skip to end
        ; if number is 9 then render a bomb
        ; if the number is 11 then render a flag
        cmp r12b, 10
        jz number_zero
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

        hidden_square:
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

            cmp r12b, 11
            jnz end_square_render

            lea rcx, [flag]
            mov rdx, 0x000000ff
            jmp draw_number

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

        number_zero:
            lea rcx, [zero]
            mov rdx, 0x00ebe7e5
            jmp draw_number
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
            mov rdx, 0x00641c00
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
            mov ecx, r13d
            mov edx, r14d
            mov r8d, 30
            mov r9d, 30
            mov qword [rsp + 32], 0x002626dc
            mov [rsp + 40], r15
            call draw_rectangle
            mov byte [game_over], 1
            call set_game_over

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
        mov dword [rsp + 88], 4 ; what quality to use (5 = cleartype, 4 = antialiasing, 0 = default)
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