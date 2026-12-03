# Project 1: RV32I Processor

Siddhant Kulkarni, Akil Pugalenthi

The following files and description detail a circuit written in SystemVerilog of an unpipelined multicycle RV32I processor. The processor is broken up into 4 submodules as well as a top level module. For this project, we were provided a module which functions as both instruction and data memory.

## Immediate Generator

Most instruction words in RV32I contain an immediate value that must be sign extended in a particular way. Cross-referencing with the RVALP textbook, we created an immediate value generator that takes in the instruction bits and extracts the opcode. Once the immediate generator knows the opcode, it then knows the type of instruction and can search for the bits in the instruction word that represent the immediate value. The value is sign extended in the particular way for that specific instruction type, and outputted from the module.

## Register File

The job of the register file is to hold values for computation in the ALU or otherwise. In hardware, it is simply an array of 32 registers with 32 bits each, and takes the addresses of two source registers and destination register as inputs, and outputs the values of the source registers. The zeroth register always shows 0 and writes to the register array only happen during the positive edge of the clock.

## ALU

The ALU in an RV32I processor has two main jobs: Compute jump/branch target addresses and load/store memory addresses (PC + 4 comes from a separate adder in the top level module), and compute the arithmetic and logical operations specified by the instruction. It does this by taking in two operands and choosing an operation through a multiplexer based on the funct3 bits in the instruction word, and a single funct7 control bit when there are multiple possible operations for a given funct3 code.

## Controller

The purpose of the controller is to read from the 32 bit instruction code from the instruction register that is provided by the top module and set control signals. Based on the opcode from the instruction register, we identify which type of instruction needs to be executed. The instructions each have different states they cycle through in an FSM (Fetch, Decode, Execute, Memory fetch and store, Writeback), encoded as F = 000, D = 001, E = 010, M = 011, W = 100. For each negative edge of the clock cycle, we switch between the above mentioned states. Based on the type of instruction and state of the controller, we write output signals to the ALU, register, and memory file. Depending on the instruction type, we use combinational logic to determine the next state. A second combinational logic block decides the signal flags (like write enables, selection signals etc.) depending on the state and current instruction of the controller.

Another important design decision we made was splitting up the tasks for both rising and falling edges of the clock. The memory and register file operate on the positive edge of the clock, whereas the program counter, instruction register, and FSM operate on the negative edge of the clock. This ensures that the register is written before the program counter changes and thus saving the correct jal and auipc values.

## Top level module

The top level module is where the initial 4 modules are connected together. It is also where the other modules are connected to both instruction and data memory, and contains multiplexers controlled by the controller finite state machine module which decides what data passes through based on the type of instruction. It is also the job of the controller to act as a finite state machine through the 5 cycle states of the whole processor. The controller is connected to the write enable pins of the different modules to turn them on and off at the correct times when the instruction is propagating through the processor. Finally, it also contains the instruction register. A separate branch comparator uses funct3 to choose a signed or unsigned comparison of the two source registers and sets branch_taken, so the ALU only has to compute the branch target address.

![Block diagram of the processor](docs/images/block-diagram.png)

## Processor Operation

While the processor is written in synthesizable SystemVerilog, it does not yet run on our FPGA. Running these commands runs the testbench and records results for gtkwave.

```shell
iverilog -g2012 -o sim mp4_tb.sv
vvp sim
gtkwave mp4.vcd
```

## Simulation Results

**0-.72 us:** U type lui and first I types. The lui command writes the correct value to x1, the following addi instruction adds 0xA98 to x1 and writes the result back to x1 and each instruction passes through Fetch, Decode, Execute, and Writeback.

![Waveform, 0 to 720 ns: lui and addi](docs/images/sim-01-lui-addi.png)

**.4-2 us:** I type ALU instructions. The processor correctly executes several arithmetic and logical operations using the immediate value embedded in the instruction itself.

![Waveform, 400 ns to 2 us: I-type ALU instructions](docs/images/sim-02-itype-alu.png)

**2-2.96 us:** R type instructions, meaning funct3 is defining an operation and bit 30 in funct7 is further specifying (in the case of add/subtract).

![Waveform, 2 us to 2960 ns: R-type instructions](docs/images/sim-03-rtype.png)

**3.2-3.7 us:** Auipc, where the 20-bit immediate shifted left 12 bits is added to the program counter. The test file's comment expects 0x12345028 assuming PC starts at 0; instruction memory starts at 0x1000, so the correct value is 0x12346028, which matches.

![Waveform, 3200 to 3700 ns: auipc](docs/images/sim-04-auipc.png)

**4.24-5.2 us:** jal and jalr. Jal saves the return address to its current address + 4, and jumps to a different address. Pc_sel is set high only at writeback.

![Waveform, 4240 to 5200 ns: jal and jalr](docs/images/sim-05-jal-jalr.png)

**5.2 - 6.16 us:** When branch not taken: imem_address switches from 0000103C to 00001040 which indicates program counter + 4 which in turn indicates that when branch was not taken, it just moved to the next instruction.

![Waveform, 5200 to 6160 ns: branch not taken](docs/images/sim-06-branch-not-taken.png)

**14.8us - 16.079us:** Branch not taken and taken: imem_address jumps from 0000103C to 00001048 which indicates that branch was taken and then it jumps from 00001048 to 0000104C which indicates that the branch (bltu, unsigned) was not taken. blt on the same registers is taken (signed), jumping to 0x1060.

![Waveform, 14800 to 16079 ns: branches taken and not taken](docs/images/sim-07-branches.png)

**16.079us - 17.360 us:** stores: Four sb instructions write 0xC0 to the LED register at 0xFFFFFFFC–0xFFFFFFFF; dmem_wren pulses once in each M state. The current state shows how the store instructions only go through Fetch Decode, Execute, and memory store when no 100 appears.

![Waveform, 16079 to 17360 ns: stores](docs/images/sim-08-stores.png)

**17.360us - 19.760us:** loads: signed lb and lh return with upper bits with 1s (FFFFFFC0 and FFFFC0C0) and unsigned lbu and lhu return with 0's (000000C0 and 0000C0C0), with load instruction passing through all 5 states.

![Waveform, 17360 to 19760 ns: loads](docs/images/sim-09-loads.png)
