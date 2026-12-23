# Assignment 2 — Register and Memory Operations Analyzer

[Source code](src/register_analyzer.asm) · [SASM screenshots](docs/screenshots/)

## A. Project overview

I used NASM and the SASM debugger to trace how x86-64 instructions change registers, memory and flags. The program loads values of different widths, reads a five-element array, tests arithmetic flags and applies four bitwise operations. It stores the array and bitwise results in `.bss` for inspection. It needs no keyboard input or console output.

## B. Register organization

General-purpose registers hold numbers, addresses and intermediate results. I first loaded 100 into RAX, 250 into RBX and 500 into RCX. Writing `0x3A` to AL replaced the low byte of 100 (`0x64`), leaving RAX equal to 58. Writing `0x1234` to DX left the upper 48 bits of RDX unchanged. In the [first run](docs/screenshots/01-register-assignment.png), RDX was `0xB21234`.

| 64 bits | Low 32 | Low 16 | Bits 15–8 | Bits 7–0 |
|---|---|---|---|---|
| RAX | EAX | AX | AH | AL |
| RBX | EBX | BX | BH | BL |
| RCX | ECX | CX | CH | CL |
| RDX | EDX | DX | DH | DL |

These names select overlapping parts of each register. I stepped through four writes and recorded the value **after** each instruction. The highlighted line in SASM is the next one to execute.

| Write | RAX observed | EAX | AX | AH | AL |
|---|---|---|---|---|---|
| [Initial RAX](docs/screenshots/02-rax-initial.png) | `123456789ABCDEF0` | `9ABCDEF0` | `DEF0` | `DE` | `F0` |
| [AL = 55](docs/screenshots/03-write-al.png) | `123456789ABCDE55` | `9ABCDE55` | `DE55` | `DE` | `55` |
| [AX = 1122](docs/screenshots/04-write-ax.png) | `123456789ABC1122` | `9ABC1122` | `1122` | `11` | `22` |
| [EAX = AABBCCDD](docs/screenshots/05-write-eax.png) | `00000000AABBCCDD` | `AABBCCDD` | `CCDD` | `CC` | `DD` |

All entries are hexadecimal. I derived the smaller fields from RAX. AL and AX preserve the remaining bits. In 64-bit mode, x86 defines a 32-bit general-purpose register write as a zero-extended result. Writing EAX therefore determines all 64 bits of RAX independently of its previous value.

### Special registers

RIP points to the next instruction. RSP points to the top of the stack. RBP serves as the frame pointer here. RFLAGS contains status and control bits. GDB displays the arithmetic flags under `eflags`.

In the trace below, `pop rbx` advanced RIP by one byte and RSP by eight bytes. Then `xor rax, rax` advanced RIP by three bytes and set ZF and PF. The instruction lengths explain the different RIP increments. This trace predates the final RBP fix. The final code saves RBP and RBX and restores them in reverse order, so an additional `pop rbp` now runs before XOR.

![GDB trace of RIP, RSP and EFLAGS](docs/screenshots/06-rip-rsp-eflags.png)

CS selects the code segment, DS the default data segment, SS the stack segment and ES an extra data segment. In 64-bit mode their bases are effectively zero. I left all segment registers unchanged.

## C. Addressing modes

| Instruction | Source | Destination | Observed result |
|---|---|---|---|
| `mov rax, rbx` | Register RBX | RAX | 250 |
| `mov rcx, 100` | Immediate 100 | RCX | 100 |
| `mov rdx, 0x1234` | Immediate 0x1234 | RDX | 4660 |

A register operand reads the current contents of a register. An immediate is encoded in the instruction. [SASM register snapshot](docs/screenshots/07-register-immediate.png)

The array `numbers dq 10, 20, 30, 40, 50` occupies 40 bytes. `lea rbx, [rel numbers]` computes the address of the first element. Reading `[rbx]` then loads its value. For indexed loads, the effective address is **base + index × scale + displacement**. RBX holds the base, RCX supplies the index, the scale is eight bytes per element and the displacement is an extra byte offset.

| Mode and operand | Offset | Destination | Expected | Observed |
|---|---:|---|---:|---:|
| Direct `[numbers]` | 0 | direct_result | 10 | 10 |
| Register indirect `[rbx]` | 0 | indirect_result | 10 | 10 |
| Indexed `[rbx + rcx*8]`, RCX = 2 | 16 | indexed_result | 30 | 30 |
| Displacement `[rbx + 8]` | 8 | second_element | 20 | 20 |
| Indexed `[rbx + rcx*8]`, RCX = 2 | 16 | third_element | 30 | 30 |
| Indexed with displacement `[rbx + rcx*8 + 8]`, RCX = 3 | 32 | fifth_element | 50 | 50 |

![Six saved array values in SASM](docs/screenshots/08-memory-addressing.png)

## D. Processor flags

I stopped on each `nop` and ran `info registers rax eflags`. The table uses the width of the arithmetic instruction. The second experiment tests both CF and SF.

| Operation | Result | ZF | CF | SF | OF |
|---|---|---:|---:|---:|---:|
| 25 − 25 in RAX | `0` | 1 | 0 | 0 | 0 |
| 3 − 5 in AX | `0xFFFE` | 0 | 1 | 1 | 0 |
| 127 + 1 in AL | `0x80` | 0 | 0 | 1 | 1 |

- **ZF** indicates a zero result. Subtracting equal values set it.
- **CF** records an unsigned carry or borrow. Subtracting 5 from 3 required a borrow. The 16-bit result represents 65534 unsigned or −2 signed.
- **SF** copies the highest bit of the result. Bit 15 of AX and bit 7 of AL were both set in their respective experiments.
- **OF** indicates signed overflow. 128 fits in an unsigned byte but exceeds the signed maximum of 127. The stored byte represents −128, giving OF = 1 and CF = 0.

GDB showed `RAX = 0xFF80` in the final experiment because AH still contained `0xFF` from the subtraction.

![Three breakpoints showing the arithmetic flags](docs/screenshots/09-processor-flags.png)

## E. Bitwise operations

I reloaded AL from `bit_a` before each operation and saved each result in a separate byte. Bit positions count from zero on the right.

| Operation | A (0x3C) | B (0x0F) | Result in binary | Expected | Observed |
|---|---|---|---|---|---|
| AND | 00111100 | 00001111 | 00001100 | 0x0C | 0x0C |
| OR | 00111100 | 00001111 | 00111111 | 0x3F | 0x3F |
| XOR | 00111100 | 00001111 | 00110011 | 0x33 | 0x33 |
| NOT | 00111100 | — | 11000011 | 0xC3 | 0xC3 |

AND keeps the shared ones at bits 2 and 3. OR sets bits 0 through 5 because at least one input has a one there. XOR keeps the differing bits 0, 1, 4 and 5. NOT flips each bit of AL. The x86 definition of NOT leaves flags unchanged, so the flags still describe the earlier XOR. The intervening MOV instructions also preserve flags.

![Byte results in memory and final AL value C3 in RAX](docs/screenshots/10-bitwise-results.png)

## F. Compile and run

1. In SASM on Windows, open Settings → Build and select NASM with x64 mode. The source uses Intel syntax.
2. Open [register_analyzer.asm](src/register_analyzer.asm). Build and run it with the green Run button. Check the build log for successful completion.
3. For debugging, stop before `mov al, 0x55` and single-step with `si`. Inspect RAX after each write.
4. Stop before `mov rax, [numbers]` to check register and immediate operands. At the first NOP, inspect the six variables in section C as eight-byte values. Use all three NOPs to reproduce the flag table.
5. At `pop rbx`, inspect `and_result`, `or_result`, `xor_result` and `not_result` as hexadecimal bytes. Step through the register restores, then continue to return from main.

[Successful final build and run in SASM](docs/screenshots/11-final-run.png)

## G. Reflection

I initially looked for separate AL and DX rows in SASM. Reading the last two hexadecimal digits of RAX and the last four of RDX helped me see how the smaller registers overlap. The same technique explained why the overflow test showed FF80 in RAX when the expected byte was 80.

In C++, indexing an array hides the multiplication by the element size. Calculating the fifth element’s offset as 3 × 8 + 8 made that step explicit. I also saw why a program needs different flags for signed and unsigned arithmetic. For bitwise operations, AND with 0x0F was a practical way to isolate the low four bits of a byte.
