section .data
    value_a dq 100
    value_b dq 250
    value_c dq 500
    byte_data db 0x3A
    word_data dw 0x1234
    
    numbers dq 10, 20, 30, 40, 50
    
section .bss
    direct_result   resq 1
    indirect_result resq 1
    indexed_result  resq 1
    second_element  resq 1
    third_element   resq 1
    fifth_element   resq 1

section .text
global main
main:
    mov rbp, rsp; for correct debugging
    push rbx
    
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    mov al, [byte_data]
    mov dx, [word_data]
    ; 2 task
    mov rax, 0x123456789ABCDEF0
    mov al, 0x55
    mov ax, 0x1122
    mov eax, 0xAABBCCDD
    ; 2A
    mov rax, rbx
    mov rcx, 100
    mov rdx, 0x1234
    ; 2B 1
    mov rax, [numbers]
    mov [direct_result], rax
    ; 2B 2
    lea rbx, [rel numbers]
    mov rax, [rbx]
    mov [indirect_result], rax
    ; 2B 3
    mov rcx, 2
    mov rax, [rbx + rcx*8]
    mov [indexed_result], rax
    ; 2B 4
    mov rax, [rbx + 8]
    mov [second_element], rax

    mov rcx, 2
    mov rax, [rbx + rcx*8]
    mov [third_element], rax

    mov rcx, 3
    mov rax, [rbx + rcx*8 + 8]
    mov [fifth_element], rax
    ; 3A
    mov rax, 25
    sub rax, 25
    nop

    ; 3B and 3C
    mov ax, 3
    sub ax, 5
    nop

    ; 3D
    mov al, 127
    add al, 1
    nop
        
    pop rbx
    xor rax, rax
    ret