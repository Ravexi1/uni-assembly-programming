section .data
    number dd 10

section .bss
    result resd 1

section .text
global main
main:
    mov rbp, rsp; for correct debugging
    mov eax, [number]
    mov [result], eax

    xor rax, rax
    ret