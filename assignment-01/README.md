# Assignment 1 — Numeric Data Inspector

[Source code](src/numeric_inspector.asm) · SASM on Windows · NASM · x86-64

The program loads integers of different sizes into registers and saves 64-bit copies in memory. It then calculates six results and stores each in a separate variable in `.bss`. I checked the values in the SASM debugger.

## Environment and program structure

I used SASM on Windows in x64 mode with NASM and Intel syntax. The linker connects the startup code to the exported symbol `main`. The label `main:` marks the first instruction of my function. After storing the results, `xor rax, rax` sets the return value to zero and `ret` returns control to the caller.

| Section | Contents |
|---|---|
| `.data` | Four values of different widths and three 64-bit integers (125, 8 and −37). The seven declarations occupy 39 bytes. |
| `.bss` | Six copies and six arithmetic results. Each `resq 1` reserves eight bytes, for a total of 96 bytes. |
| `.text` | Instructions that load, copy and process the data. |

A variable such as `first_number dq 125` has an address and can be updated at runtime. NASM resolves `MULTIPLIER equ 3` at assembly time without allocating storage. The assignment specifies 125 and 8 as the multiplication inputs, so that calculation uses the two variables.

## Data representation

### One value in three number systems

Each position has a weight equal to a power of the base. Binary uses base 2 (digits 0 and 1), decimal uses base 10 (0–9), and hexadecimal uses base 16 (0–9 and A–F, where A means 10 and F means 15).

The declaration `byte_value db 0x2A` stores 42 in one byte. I can check the conversion in two ways.

- **Decimal to binary.** 42 = 32 + 8 + 2 = 2⁵ + 2³ + 2¹. Setting those three bits gives `00101010`.
- **Binary to hexadecimal.** Splitting the byte into groups of four bits gives `0010 1010`. The groups represent 2 and 10, so the hexadecimal value is `0x2A`. Converting back gives 2 × 16 + 10 = 42.

| Variable | NASM directive | Size | Hexadecimal | Decimal |
|---|---|---:|---|---:|
| `byte_value` | `db` (byte) | 8 bits | `0x2A` | 42 |
| `word_value` | `dw` (word) | 16 bits | `0x1234` | 4660 |
| `dword_value` | `dd` (doubleword) | 32 bits | `0x12345678` | 305419896 |
| `qword_value` | `dq` (quadword) | 64 bits | `0x1122334455667788` | 1234605616436508552 |

### Signed and unsigned integers

With n bits, unsigned values range from 0 to 2ⁿ − 1. Signed two’s complement values range from −2ⁿ⁻¹ to 2ⁿ⁻¹ − 1. For example, the same eight bits `11011011` represent 219 as an unsigned integer or −37 as a signed integer.

To encode −37 in eight bits, start with +37 (`00100101`), invert every bit (`11011010`) and add one (`11011011`). In the program, `signed_number` occupies 64 bits, so its representation is `0xFFFFFFFFFFFFFFDB`. Adding 8 gives `0xFFFFFFFFFFFFFFE3`, which represents −29.

### Little-endian byte order

x86-64 preserves the byte order of earlier x86 processors for compatibility. The least significant byte occupies the lowest address. This also means that reading a smaller integer at the same address gives the low bytes of the original value.

For `qword_value dq 0x1122334455667788`, the expected layout in order of increasing address is shown below. Each cell contains one hexadecimal byte.

| Offset from `qword_value` | +0 | +1 | +2 | +3 | +4 | +5 | +6 | +7 |
|---|---|---|---|---|---|---|---|---|
| Byte | `88` | `77` | `66` | `55` | `44` | `33` | `22` | `11` |

This explains a discrepancy I saw in the [SASM memory window](docs/screenshots/06-part-b-memory.png). It showed 1432778632 for `stored_qword`, exactly the value of the low four bytes interpreted together as `0x55667788`. I checked the full copy with `x/1gx &stored_qword` in GDB and got `0x1122334455667788`. To inspect the original as eight individual bytes, use `x/8bx &qword_value` at the same breakpoint.

## Data transfer and execution

A register holds a value inside the processor. A memory location has an address and keeps its contents when I reuse the register. For example, `mov r9, [first_number]` reads eight bytes from memory into R9. The reverse operation, `mov [stored_first], r9`, writes those bytes to a separate address. The destination is always on the left in these examples.

General-purpose registers hold operands and intermediate results. The instruction pointer, RIP, identifies the next instruction to execute. At a breakpoint the highlighted instruction is still pending, so stopping on the final `xor rax, rax` lets me inspect the last calculation before RAX is cleared.

| Source | Load | Register value after loading | Destination |
|---|---|---|---|
| `byte_value` | `movzx rax, byte [byte_value]` | `0x2A` | `stored_byte` |
| `word_value` | `movzx rcx, word [word_value]` | `0x1234` | `stored_word` |
| `dword_value` | `mov edx, [dword_value]` | `0x12345678` | `stored_dword` |
| `qword_value` | `mov r8, [qword_value]` | `0x1122334455667788` | `stored_qword` |
| `first_number` | `mov r9, [first_number]` | 125 | `stored_first` |
| `second_number` | `mov r10, [second_number]` | 8 | `stored_second` |

`MOVZX` widens the source by filling the high bits with zeros. The byte load clears 56 high bits and the word load clears 48. Ordinary `MOV` copies the specified width. Writing EDX also clears the high 32 bits of RDX under the x86-64 register rules.

[Register snapshot during Part B](docs/screenshots/05-part-b-registers.png) · The two invalid watches refer to the earlier practice program. The six register values are visible on the right.

![SASM after the six stores, with decimal memory watches and hexadecimal registers](docs/screenshots/06-part-b-memory.png)

## Arithmetic and verification

I used 125 in `R9` and 8 in `R10`. Before each calculation with these inputs, I copied `R9` into `RAX` so that the previous result would not affect the next calculation.

| Calculation | Instruction | Memory variable | Expected | Observed |
|---|---|---|---:|---:|
| 125 + 8 | `add` | `sum_result` | 133 | 133 |
| 125 − 8 | `sub` | `difference_result` | 117 | 117 |
| 125 × 8 | `imul` | `product_result` | 1000 | 1000 |
| 125 ÷ 8, quotient | `div` | `quotient_result` | 15 | 15 |
| 125 ÷ 8, remainder | `div` | `remainder_result` | 5 | 5 |
| −37 + 8 | `add` | `signed_result` | −29 | −29 |

### Addition, subtraction and multiplication

`add rax, r10` adds 8 to the working copy of 125. After reloading 125, `sub rax, r10` subtracts 8. The two-operand form `imul rax, r10` puts the signed product in RAX. The program saves each result before reusing RAX.

### Division

The 64-bit instruction `div r10` uses the pair `RDX:RAX` as a 128-bit dividend. I cleared `RDX` with `xor rdx, rdx` so the dividend was exactly 125. The debugger showed 15 in `RAX` and 5 in `RDX`. These values satisfy 125 = 15 × 8 + 5, with a remainder smaller than 8.

![SASM after division showing the quotient 15 in RAX and remainder 5 in RDX](docs/screenshots/07-part-c-arithmetic.png)

### Signed addition

After saving the quotient, I reused `RAX` for −37 and added 8 from `R10`. At the breakpoint before `xor rax, rax`, the register held `0xFFFFFFFFFFFFFFE3`. In 64-bit two’s complement this represents −29. The memory window showed both the original −37 and the result −29. The saved quotient was still 15.

![SASM showing all six results in memory and the signed result in RAX](docs/screenshots/08-signed-result.png)

## How to build and verify

1. In SASM, select **Settings → Build**, choose **NASM** and **x64**, then open [numeric_inspector.asm](src/numeric_inspector.asm).
2. Build and run the program. It takes no input and prints no text. Check the build log for errors.
3. Set breakpoints on `mov rax, [signed_number]`, the final `xor rax, rax`, and `mov rax, r9` immediately after the six stores. Start debugging, stop at the first breakpoint after the stores and open the Registers and Memory panels. Add the six destination names from the transfer table without brackets. Compare them with the registers before arithmetic changes RAX and RDX.
4. Stop on `mov rax, [signed_number]` to see the division results in RAX and RDX. Continue to the final `xor rax, rax` and compare the six result variables with the table above. Use `x/1gd &signed_result` in GDB to read the signed 64-bit result in decimal.
5. Continue execution to return from `main`.

## Reflection

In C++, I would write `result = number;` and leave the transfer to the compiler. Stepping through two `mov` instructions showed me exactly when the copy reached memory. Clearing RAX afterwards left the stored value unchanged. I used the same idea to keep the quotient while reusing RAX for signed addition.

The most confusing result was the shorter value displayed for `stored_qword`. Comparing the low four bytes with the full eight-byte GDB read helped me understand why the width of a memory read matters. I also learned to check which instruction is highlighted before interpreting a register value.
