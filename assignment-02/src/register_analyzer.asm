section .data
    value_a    dq 100
    value_b    dq 250
    value_c    dq 500
    byte_data  db 0x3A
    word_data  dw 0x1234
    numbers    dq 10, 20, 30, 40, 50

    bit_a      db 0x3C              ; 00111100
    bit_b      db 0x0F              ; 00001111

section .bss
    ; Each array element occupies eight bytes.
    direct_result   resq 1
    indirect_result resq 1
    indexed_result  resq 1
    second_element  resq 1
    third_element   resq 1
    fifth_element   resq 1

    ; Each bitwise operation produces one byte.
    and_result      resb 1
    or_result       resb 1
    xor_result      resb 1
    not_result      resb 1

section .text
global main

main:
    ; Preserve the caller's nonvolatile registers.
    push rbp
    mov rbp, rsp
    push rbx

    ; 1A. Load values into registers of different widths.
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    mov al, [byte_data]             ; Replace only the low byte of RAX.
    mov dx, [word_data]             ; Keep the upper 48 bits of RDX.

    ; Inspect RAX after each write to an overlapping register.
    mov rax, 0x123456789ABCDEF0
    mov al, 0x55
    mov ax, 0x1122
    mov eax, 0xAABBCCDD             ; Writing EAX clears the upper half of RAX.

    ; 2A. Copy a register, then load two immediate values.
    mov rax, rbx
    mov rcx, 100
    mov rdx, 0x1234

    ; 2B. Read numbers[0] directly by label.
    mov rax, [numbers]
    mov [direct_result], rax

    ; LEA computes the address. The next MOV reads the first element.
    lea rbx, [rel numbers]
    mov rax, [rbx]
    mov [indirect_result], rax

    ; Scale the index by the size of a quadword.
    mov rcx, 2
    mov rax, [rbx + rcx*8]
    mov [indexed_result], rax

    ; Access elements by displacement, index, and both together.
    mov rax, [rbx + 8]              ; numbers[1]
    mov [second_element], rax

    mov rcx, 2
    mov rax, [rbx + rcx*8]          ; numbers[2]
    mov [third_element], rax

    mov rcx, 3
    mov rax, [rbx + rcx*8 + 8]      ; numbers[4] at byte offset 32
    mov [fifth_element], rax

    ; 3. Break on each NOP to inspect the preceding operation's flags.
    mov rax, 25
    sub rax, 25                     ; Zero result sets ZF.
    nop

    mov ax, 3
    sub ax, 5                       ; Borrow sets CF. Bit 15 sets SF.
    nop

    mov al, 127
    add al, 1                       ; Signed overflow sets OF without a carry.
    nop

    ; 4. Reload the original byte before each independent operation.
    mov al, [bit_a]
    and al, [bit_b]                 ; Keep bits set in both operands.
    mov [and_result], al

    mov al, [bit_a]
    or al, [bit_b]                  ; Set bits present in either operand.
    mov [or_result], al

    mov al, [bit_a]
    xor al, [bit_b]                 ; Set bits where the operands differ.
    mov [xor_result], al

    mov al, [bit_a]
    not al                          ; Invert all eight bits without changing flags.
    mov [not_result], al

    ; Restore registers in reverse order and return zero.
    pop rbx
    pop rbp
    xor rax, rax
    ret
