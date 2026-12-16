section .data
    byte_value    db 0x2A
    word_value    dw 0x1234
    dword_value   dd 0x12345678
    qword_value   dq 0x1122334455667788

    first_number  dq 125
    second_number dq 8
    signed_number dq -37

    MULTIPLIER equ 3

section .bss
    stored_byte    resq 1
    stored_word    resq 1
    stored_dword   resq 1
    stored_qword   resq 1
    stored_first   resq 1
    stored_second  resq 1
    
    sum_result         resq 1
    difference_result  resq 1
    product_result     resq 1
    quotient_result    resq 1
    remainder_result   resq 1
    
    signed_result resq 1

section .text
global main
main:
    mov rbp, rsp; for correct debugging
    movzx rax, byte [byte_value]
    movzx rcx, word [word_value]
    mov edx, [dword_value]
    mov r8, [qword_value]

    mov r9, [first_number]
    mov r10, [second_number]
    mov [stored_byte], rax
    mov [stored_word], rcx
    mov [stored_dword], rdx
    mov [stored_qword], r8
    mov [stored_first], r9
    mov [stored_second], r10

    ; Part C
    mov rax, r9
    add rax, r10
    mov [sum_result], rax

    mov rax, r9
    sub rax, r10
    mov [difference_result], rax

    mov rax, r9
    imul rax, r10
    mov [product_result], rax

    mov rax, r9
    xor rdx, rdx
    div r10
    mov [quotient_result], rax
    mov [remainder_result], rdx
    
    mov rax, [signed_number]
    add rax, r10
    mov [signed_result], rax
    
    xor rax, rax
    ret