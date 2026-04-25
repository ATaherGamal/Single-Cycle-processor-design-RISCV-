# RISC-V Single-Cycle Processor Design

## Project Overview

This project implements a **RISC-V processor** in Verilog using Vivado design suite. It includes two main implementations:

1. **Single-Cycle Processor** - A basic single-cycle implementation where each instruction executes in one clock cycle
2. **Pipelined Processor** (Bonus) - An advanced pipelined architecture with 5 stages for improved throughput

## Project Structure

```
Single_Cycle processor/
├── Single_Cycle processor.xpr          # Main Vivado project file
├── Single_Cycle processor.srcs/        # Source files
│   ├── sources_1/new/
│   │   └── riscv.v                     # Single-cycle processor RTL
│   └── sim_1/new/
│       └── tb_RISCV_Single.v           # Single-cycle testbench
├── Single_Cycle processor.runs/        # Synthesis & Implementation results
│   └── synth_1/
│       ├── RISCV_Single.dcp            # Design checkpoint
│       └── RISCV_Single_utilization_synth.rpt  # Resource utilization
│
├── pipeline_hazard_bonus/              # Bonus pipelined implementation
│   ├── pipeline_hazard.xpr             # Pipelined Vivado project
│   ├── pipeline_hazard.srcs/
│   │   ├── sources_1/new/
│   │   │   └── ALU.v                   # Arithmetic Logic Unit
│   │   └── sim_1/new/
│   │       └── tb_RISCV_Pipelined.v    # Pipelined testbench
│   └── pipeline_hazard.runs/           # Synthesis results
│
├── CSCI311_DOC.docx                    # Project documentation
├── CSCI311_Presentation.pdf            # Project presentation
└── vivado.jou                          # Vivado journal log
```

## Key Features

### Single-Cycle Processor
- **Architecture**: 5-stage datapath (Fetch, Decode, Execute, Memory, Writeback) executed in one cycle
- **Instruction Set**: RISC-V base integer instruction set (RV32I)
- **Components**:
  - Instruction Memory
  - Register File (32 registers, 32-bit)
  - ALU (Arithmetic Logic Unit)
  - Data Memory
  - Control Unit
  - MUX and Adder units for PC management

### Pipelined Processor (Bonus)
- **Architecture**: 5-stage pipeline
  - **IF** (Instruction Fetch)
  - **ID** (Instruction Decode)
  - **EX** (Execute) - includes ALU operations
  - **MEM** (Memory Access)
  - **WB** (Write Back)
- **Hazard Handling**: Implements pipeline hazard mitigation strategies
- **Performance**: Improved throughput compared to single-cycle design

## Supported Instructions

The processor supports essential RISC-V instructions including:
- **Arithmetic**: ADD, SUB, ADDI
- **Logical**: AND, OR, XOR, ANDI, ORI, XORI
- **Shift**: SLL, SRL, SRA, SLLI, SRLI, SRAI
- **Memory**: LW (Load Word), SW (Store Word)
- **Branch**: BEQ, BNE, BLT, BGE
- **Jump**: JAL, JALR

## Getting Started

### Prerequisites
- Vivado Design Suite (2020.x or later)
- Verilog HDL knowledge
- Windows/Linux/macOS system

### Opening the Projects

1. **Single-Cycle Implementation**:
   ```bash
   vivado Single_Cycle\ processor.xpr
   ```

2. **Pipelined Implementation**:
   ```bash
   vivado pipeline_hazard_bonus/pipeline_hazard.xpr
   ```

### Simulation

1. Open the desired project in Vivado
2. Navigate to **Simulation** → **Run Simulation**
3. The testbench files will exercise the processor with various instruction sequences
4. View waveforms to analyze behavior

### Synthesis & Implementation

1. Right-click on the project in Vivado
2. Select **Run Synthesis**
3. After synthesis completes, select **Run Implementation**
4. View resource utilization reports in the `*.runs/synth_1/` directory

## Design Metrics

### Single-Cycle Processor
- **Clock Cycles per Instruction (CPI)**: 1
- **Critical Path**: Determined by longest combinational delay
- **Resource Utilization**: See `RISCV_Single_utilization_synth.rpt`

### Pipelined Processor
- **Clock Cycles per Instruction (CPI)**: ~1.5-2 (accounting for hazards)
- **Throughput**: 1 instruction per cycle (steady-state)
- **Resource Utilization**: See `RISCV_Pipelined_utilization_synth.rpt`

## Files Description

| File | Purpose |
|------|---------|
| `riscv.v` | Single-cycle processor RTL implementation |
| `ALU.v` | Arithmetic Logic Unit used in pipelined design |
| `tb_RISCV_Single.v` | Testbench for single-cycle processor |
| `tb_RISCV_Pipelined.v` | Testbench for pipelined processor |
| `RISCV_Single.dcp` | Synthesis design checkpoint |
| `RISCV_Pipelined.dcp` | Pipelined design checkpoint |
| `CSCI311_DOC.docx` | Comprehensive project documentation |
| `CSCI311_Presentation.pdf` | Project presentation slides |

## Testing

Each implementation includes comprehensive testbenches that verify:
- Instruction execution correctness
- Register file operations
- Memory read/write operations
- Branch and jump operations
- ALU functionality
- Pipeline behavior (for pipelined version)

## Results & Performance

Detailed performance metrics and synthesis reports are available in:
- Single-cycle: `Single_Cycle processor.runs/synth_1/`
- Pipelined: `pipeline_hazard_bonus/pipeline_hazard.runs/synth_1/`

## Documentation

For detailed information about:
- Design methodology
- Architecture specifications
- Implementation details
- Performance analysis

Please refer to `CSCI311_DOC.docx` and `CSCI311_Presentation.pdf`

## Authors

**Ahmad Taher El-Feky**

## Course

CSCI 311 - Computer Architecture & Organization

## License

This project is provided for educational purposes.

---

**Last Updated**: April 2026
