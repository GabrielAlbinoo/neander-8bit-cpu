# Neander 8-bit CPU

## Overview

Neander is an 8-bit accumulator CPU written in Verilog. The design extends the Neander instruction set with subtraction and uses a single 256-byte memory for instructions and data. The FPGA implementation met its **50 MHz** clock constraint on a Xilinx Artix-7 using **66 LUTs, 58 flip-flops and one RAMB18**.

[Run the tests](#getting-started) · [Simulation results](#simulation-results) · [FPGA implementation](#fpga-implementation) · [RTL](rtl/)

## Architecture

The [control unit](rtl/neander.v) executes each instruction in four clock cycles. The CPU updates registers on the rising edge. The [memory](rtl/memory.v) samples the address, data and write enable on the falling edge, giving each transfer half a clock period. The default model uses a Verilog array. The `XILINX_BRAM` option connects to an external `neander_bram` IP with a 256 × 8-bit single port and write-first behavior.

| State | Operation |
|---|---|
| `FETCH_OPCODE` | Send the program counter (PC) to memory and increment the PC. |
| `FETCH_OPERAND` | Capture the opcode in the instruction register (IR). For two-byte instructions, request the address byte and advance the PC. |
| `DECODE` | Latch the operand address and present it to memory when required. |
| `EXECUTE` | Update the accumulator (AC), write memory, branch or enter the halt state. |

The [ALU](rtl/alu.v) derives the zero and negative flags from the current accumulator. The [decoder](rtl/op_decoder.v) uses them for conditional jumps. After `HLT`, the processor holds `halt` high until an active-high asynchronous reset. Reset clears the CPU registers and preserves memory contents.

## Instruction Set

Opcodes are hexadecimal. Each instruction takes one byte for the opcode and, where shown, one byte for the address `a`. Arithmetic wraps modulo 256.

| Opcode | Instruction | Operation |
|---|---|---|
| `00` | `NOP` | Advance to the next instruction |
| `10` | `STA a` | Store AC at address a |
| `20` | `LDA a` | Load AC from address a |
| `30` | `ADD a` | Add memory[a] to AC |
| `40` | `OR a` | Bitwise OR of AC and memory[a] |
| `50` | `AND a` | Bitwise AND of AC and memory[a] |
| `60` | `NOT` | Invert every bit of AC |
| `80` | `JMP a` | Jump to a |
| `90` | `JN a` | Jump if bit 7 of AC is set |
| `A0` | `JZ a` | Jump if AC is zero |
| `B0` | `SUB a` | Subtract memory[a] from AC |
| `F0` | `HLT` | Stop execution |

## Verification

The [SystemVerilog testbench](verification/tb_neander.sv) runs all three programs at 50 MHz. It checks reset, monitors stores through the write-first memory port and compares the final result bytes against expected values. Each run also checks the exact cycle count, program counter and accumulator at `HLT`, then verifies that the CPU stays halted for two more cycles.

A mismatch or a 1,000-cycle timeout stops the simulation with an error.

## FPGA Implementation

The original Vivado 2026.1 implementation targeted the Artix-7 **XC7A35T** (`xc7a35tcpg236-1`). The figures below come from the routed design.

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| Slice LUTs | 66 | 20,800 | 0.32% |
| Flip-flops | 58 | 41,600 | 0.14% |
| RAMB18 blocks | 1 | 100 | 1.00% |
| DSP blocks | 0 | 90 | 0.00% |

The worst setup path runs from the falling-edge BRAM output to the rising-edge PC enable. Its timing budget is **10 ns** at 50 MHz. The worst setup slack was **+4.017 ns** and the worst hold slack was **+0.140 ns**. No constrained endpoints failed.

The [XDC](fpga/constraints.xdc) defines a 20 ns clock. One input and 52 outputs have no external delay constraints. Board deployment requires pin assignments, I/O standards and interface timing constraints.

[Post-route utilization](reports/utilization.rpt) · [Timing summary](reports/timing.rpt)

## Simulation Results

Times include `HLT` and exclude reset and testbench readback. The two subtraction programs illustrate the trade-off between code size and execution time.

| Program | Code size | Instructions executed | Cycles | Time at 50 MHz |
|---|---:|---:|---:|---:|
| [9 × 5 by repeated addition](programs/multiplication/multiply_9x5.asm) | 19 bytes | 41 | 164 | 3.28 µs |
| [Unrolled 3 × 3 subtraction](programs/matrix_subtraction/matrix.asm) | 55 bytes | 28 | 112 | 2.24 µs |
| [Loop-based 3 × 3 subtraction](programs/matrix_subtraction/matrix_loop.asm) | 39 bytes | 162 | 648 | 12.96 µs |

### Multiplication

The program adds 9 five times, writes **45** (`0x2D`) to address `0x82` and loads the product into AC. In the timing simulation, `halt` rises with `AC = 0x2D` and `PC = 0x13`.

![Timing simulation of the final addition and halt](docs/waveforms/multiply_9x5_timing_3.png)

### Matrix subtraction

The input matrices start at `0x80` and `0x90`. Both programs store the same nine signed results at `0xA0–0xA8` in row-major order. The loop rewrites its own load and store operands, saving **16 bytes** of code at the cost of **536 extra cycles**.

```text
     A              B              A − B
  8  5  3        2  3  1         6   2   2
  4  9  7   −    5  4  2    =   −1   5   5
  6  2  1        1  6  3         5  −4  −2
```

The final subtraction computes 1 − 3. The waveform shows the two's complement result `0xFE` in AC before the store to `0xA8`.

![Functional simulation of the last row of the unrolled subtraction](docs/waveforms/matrix_functional_3.png)

The [original Vivado captures](docs/waveforms/) label the instruction register and operand address outputs as `ri_out` and `re_out`. These correspond to `ir_out` and `operand_addr_out` in the RTL.

## Getting Started

Install Icarus Verilog and run these commands from the repository root. The default memory model loads the supplied `.mem` images directly.

```sh
iverilog -g2012 -I rtl -s tb_neander -o neander.vvp rtl/neander.v rtl/alu.v rtl/op_decoder.v rtl/memory.v verification/tb_neander.sv
vvp neander.vvp
```

A successful run prints one line per program.

```text
PASS  program=0  cycles=164  time=3280 ns  PC=13  AC=2d
PASS  program=1  cycles=112  time=2240 ns  PC=37  AC=fe
PASS  program=2  cycles=648  time=12960 ns  PC=27  AC=ff
```

To inspect a single execution, use `+program=0` for multiplication, `+program=1` for unrolled subtraction or `+program=2` for loop-based subtraction. Add `+trace` to write a waveform for GTKWave.

```sh
vvp neander.vvp +program=2 +trace
gtkwave neander.vcd
```
