default rel
 
%macro WRITE 2
    mov eax, 1
    mov edi, 1
    lea rsi, [rel %1]
    mov edx, %2
    syscall
%endmacro
 
global _start
 
section .data
    prompt          db "Enter hourglass size (7-35), or 0 to exit: "
prompt_len      equ $ - prompt
    invalid_msg     db "Please enter a valid size.", 10
invalid_len     equ $ - invalid_msg
    too_small_msg   db "Hourglass size is too low. Try 7 or higher.", 10
too_small_len   equ $ - too_small_msg
    too_large_msg   db "Hourglass size is too high. Try 35 or lower.", 10
too_large_len   equ $ - too_large_msg
    even_msg        db "Even size has no center row, so the size was changed to "
even_msg_len   equ $ - even_msg
    newline         db 10
newline_len     equ $ - newline
 
    ; Yellow outline and brown sand, using terminal colors.
    yellow_star     db 27, "[38;5;220m* ", 27, "[0m"
yellow_star_len equ $ - yellow_star
    brown_star      db 27, "[38;5;94m* ", 27, "[0m"
brown_star_len  equ $ - brown_star
    blank_cell      db "  "
blank_cell_len  equ $ - blank_cell
 
section .bss
    input_buf      resb 128
    input_len      resd 1
    size           resd 1
    row            resd 1
    col            resd 1
    edge           resd 1
    right_edge     resd 1
    middle         resd 1
    sand_start     resd 1
    negative       resd 1
    digit_found    resd 1
    value          resd 1
    number_buf     resb 16
 
section .text
_start:
.read_size:
    WRITE prompt, prompt_len
 
    ; Raw sys_read: fd 0, input buffer, maximum 128 bytes.
    xor eax, eax
    xor edi, edi
    lea rsi, [rel input_buf]
    mov edx, 128
    syscall
    test rax, rax
    jle .exit_program
    mov [rel input_len], eax
 
    ; Parse optional whitespace, sign, digits, and trailing whitespace.
    mov dword [rel negative], 0
    mov dword [rel digit_found], 0
    mov dword [rel value], 0
    xor ebx, ebx
    lea rsi, [rel input_buf]
 
.skip_leading:
    cmp ebx, [rel input_len]
    jae .invalid_input
    mov al, [rsi + rbx]
    cmp al, ' '
    je .skip_one_leading
    cmp al, 9
    je .skip_one_leading
    cmp al, 10
    je .skip_one_leading
    cmp al, 13
    je .skip_one_leading
    jmp .check_sign
 
.skip_one_leading:
    inc ebx
    jmp .skip_leading
 
.check_sign:
    mov al, [rsi + rbx]
    cmp al, '-'
    jne .check_plus
    mov dword [rel negative], 1
    inc ebx
    jmp .parse_digits
 
.check_plus:
    cmp al, '+'
    jne .parse_digits
    inc ebx
 
.parse_digits:
    cmp ebx, [rel input_len]
    jae .digits_finished
    movzx eax, byte [rsi + rbx]
    cmp al, '0'
    jb .trailing_whitespace
    cmp al, '9'
    ja .trailing_whitespace
    sub eax, '0'
 
    ; Saturate large values so they safely fail the 7-35 size check.
    mov ecx, [rel value]
    cmp ecx, 1000
    jae .keep_saturated
    imul ecx, ecx, 10
    add ecx, eax
    cmp ecx, 1000
    jle .save_value
    mov ecx, 1000
.save_value:
    mov [rel value], ecx
.keep_saturated:
    mov dword [rel digit_found], 1
    inc ebx
    jmp .parse_digits
 
.trailing_whitespace:
    cmp ebx, [rel input_len]
    jae .digits_finished
    mov al, [rsi + rbx]
    cmp al, ' '
    je .skip_one_trailing
    cmp al, 9
    je .skip_one_trailing
    cmp al, 10
    je .skip_one_trailing
    cmp al, 13
    je .skip_one_trailing
    jmp .invalid_input
 
.skip_one_trailing:
    inc ebx
    jmp .trailing_whitespace
 
.digits_finished:
    cmp dword [rel digit_found], 1
    jne .invalid_input
 
    mov eax, [rel value]
    cmp dword [rel negative], 0
    je .save_size
    neg eax
.save_size:
    mov [rel size], eax
 
    cmp dword [rel size], 0
    je .exit_program
    cmp dword [rel size], 7
    jl .too_small
    cmp dword [rel size], 35
    jg .too_large
 
    ; Change an even size to the next odd size.
    mov eax, [rel size]
    test eax, 1
    jnz .prepare_shape
    inc eax
    mov [rel size], eax
    WRITE even_msg, even_msg_len
    call .print_size
    WRITE newline, newline_len
 
.prepare_shape:
    mov eax, [rel size]
    shr eax, 1
    mov [rel middle], eax
 
    ; sand_start = size - max(2, size // 4)
    mov eax, [rel size]
    shr eax, 2
    cmp eax, 2
    jge .sand_amount_ready
    mov eax, 2
.sand_amount_ready:
    mov ecx, [rel size]
    sub ecx, eax
    mov [rel sand_start], ecx
 
    mov dword [rel row], 0
.row_loop:
    mov eax, [rel row]
    cmp eax, [rel size]
    jge .read_size
 
    ; edge = min(row, size - 1 - row)
    mov eax, [rel size]
    dec eax
    sub eax, [rel row]
    mov ecx, [rel row]
    cmp ecx, eax
    jle .edge_ready
    mov ecx, eax
.edge_ready:
    mov [rel edge], ecx
 
    ; right_edge = size - 1 - edge
    mov eax, [rel size]
    dec eax
    sub eax, [rel edge]
    mov [rel right_edge], eax
 
    mov dword [rel col], 0
.column_loop:
    mov eax, [rel col]
    cmp eax, [rel size]
    jge .finish_row
 
    ; First and last rows are fully yellow.
    cmp dword [rel row], 0
    je .print_yellow
    mov eax, [rel size]
    dec eax
    cmp [rel row], eax
    je .print_yellow
 
    ; Sloping yellow outline.
    mov eax, [rel col]
    cmp eax, [rel edge]
    je .print_yellow
    cmp eax, [rel right_edge]
    je .print_yellow
 
    ; Fill only inside the lower part with brown sand.
    mov eax, [rel row]
    cmp eax, [rel middle]
    jle .print_blank
    cmp eax, [rel sand_start]
    jl .print_blank
    mov eax, [rel col]
    cmp eax, [rel edge]
    jle .print_blank
    cmp eax, [rel right_edge]
    jge .print_blank
    jmp .print_brown
 
.print_yellow:
    WRITE yellow_star, yellow_star_len
    jmp .next_column
.print_brown:
    WRITE brown_star, brown_star_len
    jmp .next_column
.print_blank:
    WRITE blank_cell, blank_cell_len
.next_column:
    inc dword [rel col]
    jmp .column_loop
 
.finish_row:
    WRITE newline, newline_len
    inc dword [rel row]
    jmp .row_loop
 
.too_small:
    WRITE too_small_msg, too_small_len
    jmp .read_size
.too_large:
    WRITE too_large_msg, too_large_len
    jmp .read_size
.invalid_input:
    WRITE invalid_msg, invalid_len
    jmp .read_size
 
; Print the adjusted positive size without using a C library.
.print_size:
    mov eax, [rel size]
    lea rdi, [rel number_buf + 16]
    xor ecx, ecx
.convert_digit:
    xor edx, edx
    mov ebx, 10
    div ebx
    add dl, '0'
    dec rdi
    mov [rdi], dl
    inc ecx
    test eax, eax
    jnz .convert_digit
    mov rsi, rdi
    mov edx, ecx
    mov eax, 1
    mov edi, 1
    syscall
    ret
 
.exit_program:
    mov eax, 60
    xor edi, edi
    syscall
