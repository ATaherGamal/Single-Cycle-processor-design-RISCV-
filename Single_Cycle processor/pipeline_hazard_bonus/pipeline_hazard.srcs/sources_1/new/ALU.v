`timescale 1ns/1ps

// =========================================================
// TASK 1 - ALU & Arithmetic Logic
// =========================================================
module ALU (
    input  [63:0] A,
    input  [63:0] B,
    input  [3:0]  ALUControl,
    output reg [63:0] Result,
    output Zero,
    output Less
);
    localparam ALU_ADD = 4'b0000,
               ALU_SUB = 4'b0001,
               ALU_AND = 4'b0010,
               ALU_OR  = 4'b0011,
               ALU_XOR = 4'b0100,
               ALU_SLL = 4'b0101,
               ALU_SRL = 4'b0110,
               ALU_SLT = 4'b0111;

    wire [5:0] shamt = B[5:0];

    always @(*) begin
        case (ALUControl)
            ALU_ADD: Result = A + B;
            ALU_SUB: Result = A - B;
            ALU_AND: Result = A & B;
            ALU_OR : Result = A | B;
            ALU_XOR: Result = A ^ B;
            ALU_SLL: Result = A << shamt;
            ALU_SRL: Result = A >> shamt;
            ALU_SLT: Result = ($signed(A) < $signed(B)) ? 64'd1 : 64'd0;
            default: Result = 64'd0;
        endcase
    end

    assign Zero = (Result == 64'd0);
    assign Less = ($signed(A) < $signed(B));
endmodule

// =========================================================
// TASK 2 - Control Unit
// =========================================================
module ControlUnit (
    input  [6:0] Opcode,
    input  [2:0] Funct3,
    input  [6:0] Funct7,
    output       RegWrite,
    output       MemWrite,
    output       MemRead,
    output       ALUSrc,
    output       MemToReg,
    output       Branch,
    output [3:0] ALUControl
);
    reg regWrite_r, memWrite_r, memRead_r, aluSrc_r, memToReg_r, branch_r;
    reg [3:0] aluCtrl_r;
    assign RegWrite = regWrite_r;
    assign MemWrite = memWrite_r;
    assign MemRead  = memRead_r;
    assign ALUSrc   = aluSrc_r;
    assign MemToReg = memToReg_r;
    assign Branch   = branch_r;
    assign ALUControl = aluCtrl_r;

    localparam OPC_R      = 7'b0110011,
               OPC_I      = 7'b0010011,
               OPC_LOAD   = 7'b0000011,
               OPC_STORE  = 7'b0100011,
               OPC_BRANCH = 7'b1100011;

    always @(*) begin
        regWrite_r = 0; memWrite_r = 0; memRead_r = 0;
        aluSrc_r = 0; memToReg_r = 0; branch_r = 0;
        aluCtrl_r = 4'b0000;

        case (Opcode)
            OPC_R: begin
                regWrite_r = 1;
                case ({Funct7,Funct3})
                    {7'b0000000,3'b000}: aluCtrl_r = 4'b0000; // add
                    {7'b0100000,3'b000}: aluCtrl_r = 4'b0001; // sub
                    {7'b0000000,3'b111}: aluCtrl_r = 4'b0010; // and
                    {7'b0000000,3'b110}: aluCtrl_r = 4'b0011; // or
                    {7'b0000000,3'b100}: aluCtrl_r = 4'b0100; // xor
                    {7'b0000000,3'b001}: aluCtrl_r = 4'b0101; // sll
                    {7'b0000000,3'b101}: aluCtrl_r = 4'b0110; // srl
                    {7'b0000000,3'b010}: aluCtrl_r = 4'b0111; // slt
                    default: aluCtrl_r = 4'b0000;
                endcase
            end
            OPC_I: begin
                regWrite_r = 1; aluSrc_r = 1;
                case (Funct3)
                    3'b000: aluCtrl_r = 4'b0000; // addi
                    3'b100: aluCtrl_r = 4'b0100; // xori
                    3'b110: aluCtrl_r = 4'b0011; // ori
                    3'b111: aluCtrl_r = 4'b0010; // andi
                    3'b001: aluCtrl_r = 4'b0101; // slli
                    3'b101: aluCtrl_r = 4'b0110; // srli
                    default: aluCtrl_r = 4'b0000;
                endcase
            end
            OPC_LOAD: begin
                regWrite_r = 1; aluSrc_r = 1; memToReg_r = 1; memRead_r = 1;
                aluCtrl_r = 4'b0000;
            end
            OPC_STORE: begin
                memWrite_r = 1; aluSrc_r = 1; aluCtrl_r = 4'b0000;
            end
            OPC_BRANCH: begin
                branch_r = 1;
                case (Funct3)
                    3'b000: aluCtrl_r = 4'b0001; // beq
                    3'b100: aluCtrl_r = 4'b0111; // blt
                    default: aluCtrl_r = 4'b0001;
                endcase
            end
            default: begin end
        endcase
    end
endmodule

// =========================================================
// TASK 3 - Register File & Immediate Generator
// =========================================================
module RegisterFile (
    input         Clk,
    input         RegWrite,
    input  [4:0]  ReadReg1,
    input  [4:0]  ReadReg2,
    input  [4:0]  WriteReg,
    input  [63:0] WriteData,
    output [63:0] ReadData1,
    output [63:0] ReadData2
);
    reg [63:0] regs [0:31];
    integer i;
    initial for (i=0;i<32;i=i+1) regs[i]=64'd0;

    assign ReadData1 = (ReadReg1==0)?64'd0:regs[ReadReg1];
    assign ReadData2 = (ReadReg2==0)?64'd0:regs[ReadReg2];

    always @(posedge Clk) begin
        if (RegWrite && WriteReg!=0) regs[WriteReg] <= WriteData;
        regs[0] <= 64'd0;
    end
endmodule

module ImmGen (
    input  [31:0] Instruction,
    output reg [63:0] ImmExt
);
    wire [6:0] opcode = Instruction[6:0];
    always @(*) begin
        case (opcode)
            7'b0010011, 7'b0000011: ImmExt = {{52{Instruction[31]}}, Instruction[31:20]};
            7'b0100011: ImmExt = {{52{Instruction[31]}}, Instruction[31:25], Instruction[11:7]};
            7'b1100011: ImmExt = {{51{Instruction[31]}}, Instruction[31], Instruction[7],
                                  Instruction[30:25], Instruction[11:8], 1'b0};
            default: ImmExt = 64'd0;
        endcase
    end
endmodule

// =========================================================
// TASK 4 - Program Counter
// =========================================================
module PC_Reg (
    input        Clk,
    input        Reset,
    input [63:0] NextPC,
    output reg [63:0] PC
);
    always @(posedge Clk or posedge Reset) begin
        if (Reset) PC <= 64'd0;
        else       PC <= NextPC;
    end
endmodule

// =========================================================
// TASK 5 - Instruction Memory & Data Memory
// =========================================================
module InstMem (
    input  [63:0] Addr,
    output [31:0] Instruction
);
    reg [31:0] mem [0:255];
    initial begin
        mem[0]  = 32'h00700013; // addi x0,x0,7
        mem[1]  = 32'h09000193; // addi x3,x0,144
        mem[2]  = 32'h00400D93; // addi x27,x0,4
        mem[3]  = 32'h01B18CB3; // add x25,x3,x27
        mem[4]  = 32'h003CE0B3; // or x1,x25,x3
        mem[5]  = 32'h01B09733; // sll x14,x1,x27
        mem[6]  = 32'h40E70F33; // sub x30,x14,x14
        mem[7]  = 32'h04E03823; // sd x14,80(x0)
        mem[8]  = 32'h05003E83; // ld x29,80(x0)
        mem[9]  = 32'h00170893; // addi x17,x14,1
        mem[10] = 32'h011E8663; // beq x29,x17,L1
        mem[11] = 32'h00170293; // addi x5,x14,1
        mem[12] = 32'h00000463; // beq x0,x0,END
        mem[13] = 32'h02B00293; // L1: addi x5,x0,43
        mem[14] = 32'h00000013; // END: addi x0,x0,0
    end
    assign Instruction = mem[Addr[63:2]];
endmodule

module DataMem (
    input         Clk,
    input  [63:0] Address,
    input  [63:0] WriteData,
    input         MemRead,
    input         MemWrite,
    output [63:0] ReadData
);
    reg [63:0] mem [0:255];
    assign ReadData = MemRead ? mem[Address[63:3]] : 64'd0;
    always @(posedge Clk) if(MemWrite) mem[Address[63:3]] <= WriteData;
endmodule

// =========================================================
// PIPELINE REGISTERS
// =========================================================

// IF/ID Pipeline Register
module PipelineReg_IFID (
    input        Clk,
    input        Reset,
    input        Stall,
    input        Flush,
    input  [63:0] PC_in,
    input  [31:0] Instr_in,
    output reg [63:0] PC_out,
    output reg [31:0] Instr_out
);
    always @(posedge Clk or posedge Reset) begin
        if (Reset || Flush) begin
            PC_out <= 64'd0;
            Instr_out <= 32'h00000013; // nop
        end
        else if (!Stall) begin
            PC_out <= PC_in;
            Instr_out <= Instr_in;
        end
    end
endmodule

// ID/EX Pipeline Register
module PipelineReg_IDEX (
    input        Clk,
    input        Reset,
    input        Flush,
    input        RegWrite_in,
    input        MemWrite_in,
    input        MemRead_in,
    input        ALUSrc_in,
    input        MemToReg_in,
    input        Branch_in,
    input  [3:0] ALUControl_in,
    input  [63:0] PC_in,
    input  [63:0] RD1_in,
    input  [63:0] RD2_in,
    input  [63:0] Imm_in,
    input  [4:0] RS1_in,
    input  [4:0] RS2_in,
    input  [4:0] RD_in,
    input  [2:0] Funct3_in,
    output reg RegWrite_out,
    output reg MemWrite_out,
    output reg MemRead_out,
    output reg ALUSrc_out,
    output reg MemToReg_out,
    output reg Branch_out,
    output reg [3:0] ALUControl_out,
    output reg [63:0] PC_out,
    output reg [63:0] RD1_out,
    output reg [63:0] RD2_out,
    output reg [63:0] Imm_out,
    output reg [4:0] RS1_out,
    output reg [4:0] RS2_out,
    output reg [4:0] RD_out,
    output reg [2:0] Funct3_out
);
    always @(posedge Clk or posedge Reset) begin
        if (Reset || Flush) begin
            RegWrite_out <= 0;
            MemWrite_out <= 0;
            MemRead_out <= 0;
            ALUSrc_out <= 0;
            MemToReg_out <= 0;
            Branch_out <= 0;
            ALUControl_out <= 4'd0;
            PC_out <= 64'd0;
            RD1_out <= 64'd0;
            RD2_out <= 64'd0;
            Imm_out <= 64'd0;
            RS1_out <= 5'd0;
            RS2_out <= 5'd0;
            RD_out <= 5'd0;
            Funct3_out <= 3'b000;
        end
        else begin
            RegWrite_out <= RegWrite_in;
            MemWrite_out <= MemWrite_in;
            MemRead_out <= MemRead_in;
            ALUSrc_out <= ALUSrc_in;
            MemToReg_out <= MemToReg_in;
            Branch_out <= Branch_in;
            ALUControl_out <= ALUControl_in;
            PC_out <= PC_in;
            RD1_out <= RD1_in;
            RD2_out <= RD2_in;
            Imm_out <= Imm_in;
            RS1_out <= RS1_in;
            RS2_out <= RS2_in;
            RD_out <= RD_in;
            Funct3_out <= Funct3_in;
        end
    end
endmodule

// EX/MEM Pipeline Register
module PipelineReg_EXMEM (
    input        Clk,
    input        Reset,
    input        RegWrite_in,
    input        MemWrite_in,
    input        MemRead_in,
    input        MemToReg_in,
    input        Branch_in,
    input  [63:0] ALUResult_in,
    input  [63:0] RD2_in,
    input  [4:0] RD_in,
    input  [63:0] PC_in,
    input  [63:0] Imm_in,
    output reg RegWrite_out,
    output reg MemWrite_out,
    output reg MemRead_out,
    output reg MemToReg_out,
    output reg Branch_out,
    output reg [63:0] ALUResult_out,
    output reg [63:0] RD2_out,
    output reg [4:0] RD_out,
    output reg [63:0] PC_out,
    output reg [63:0] Imm_out
);
    always @(posedge Clk or posedge Reset) begin
        if (Reset) begin
            RegWrite_out <= 0;
            MemWrite_out <= 0;
            MemRead_out <= 0;
            MemToReg_out <= 0;
            Branch_out <= 0;
            ALUResult_out <= 64'd0;
            RD2_out <= 64'd0;
            RD_out <= 5'd0;
            PC_out <= 64'd0;
            Imm_out <= 64'd0;
        end
        else begin
            RegWrite_out <= RegWrite_in;
            MemWrite_out <= MemWrite_in;
            MemRead_out <= MemRead_in;
            MemToReg_out <= MemToReg_in;
            Branch_out <= Branch_in;
            ALUResult_out <= ALUResult_in;
            RD2_out <= RD2_in;
            RD_out <= RD_in;
            PC_out <= PC_in;
            Imm_out <= Imm_in;
        end
    end
endmodule

// MEM/WB Pipeline Register
module PipelineReg_MEMWB (
    input        Clk,
    input        Reset,
    input        RegWrite_in,
    input        MemToReg_in,
    input  [63:0] MemReadData_in,
    input  [63:0] ALUResult_in,
    input  [4:0] RD_in,
    output reg RegWrite_out,
    output reg MemToReg_out,
    output reg [63:0] MemReadData_out,
    output reg [63:0] ALUResult_out,
    output reg [4:0] RD_out
);
    always @(posedge Clk or posedge Reset) begin
        if (Reset) begin
            RegWrite_out <= 0;
            MemToReg_out <= 0;
            MemReadData_out <= 64'd0;
            ALUResult_out <= 64'd0;
            RD_out <= 5'd0;
        end
        else begin
            RegWrite_out <= RegWrite_in;
            MemToReg_out <= MemToReg_in;
            MemReadData_out <= MemReadData_in;
            ALUResult_out <= ALUResult_in;
            RD_out <= RD_in;
        end
    end
endmodule

// =========================================================
// FORWARDING UNIT
// =========================================================
// ForwardA/ForwardB encoding:
// 2'b00: No forwarding, use ID/EX register values
// 2'b10: Forward from EX/MEM stage (ALU result - most recent)
// 2'b01: Forward from MEM/WB stage (write-back data)
module ForwardingUnit (
    input  [4:0] ID_EX_RS1,
    input  [4:0] ID_EX_RS2,
    input  [4:0] EX_MEM_RD,
    input  [4:0] MEM_WB_RD,
    input        EX_MEM_RegWrite,
    input        MEM_WB_RegWrite,
    output reg [1:0] ForwardA,
    output reg [1:0] ForwardB
);
    always @(*) begin
        // Default: no forwarding
        ForwardA = 2'b00;
        ForwardB = 2'b00;

        // Check rs1 forwarding - Priority: EX/MEM > MEM/WB
        if (EX_MEM_RegWrite && (EX_MEM_RD != 0) && (EX_MEM_RD == ID_EX_RS1)) begin
            ForwardA = 2'b10;  // Forward from EX/MEM (more recent result)
        end
        else if (MEM_WB_RegWrite && (MEM_WB_RD != 0) && (MEM_WB_RD == ID_EX_RS1)) begin
            ForwardA = 2'b01;  // Forward from MEM/WB 
        end

        // Check rs2 forwarding - Priority: EX/MEM > MEM/WB
        if (EX_MEM_RegWrite && (EX_MEM_RD != 0) && (EX_MEM_RD == ID_EX_RS2)) begin
            ForwardB = 2'b10;  // Forward from EX/MEM (more recent result)
        end
        else if (MEM_WB_RegWrite && (MEM_WB_RD != 0) && (MEM_WB_RD == ID_EX_RS2)) begin
            ForwardB = 2'b01;  // Forward from MEM/WB
        end
    end
endmodule

// =========================================================
// HAZARD DETECTION UNIT
// =========================================================
// Detects hazards and controls pipeline stalls/flushes
module HazardDetectionUnit (
    input  [4:0] IF_ID_RS1,
    input  [4:0] IF_ID_RS2,
    input  [4:0] ID_EX_RD,
    input        ID_EX_RegWrite,
    input        ID_EX_MemRead,
    input        Branch_Taken,
    output reg   Stall,
    output reg   IF_ID_Flush,
    output reg   ID_EX_Flush
);
    always @(*) begin
        Stall = 0;
        IF_ID_Flush = 0;
        ID_EX_Flush = 0;

        // EX Hazard: Instruction in EX stage writes to register needed by instruction in ID stage
        // For non-load instructions, stall one cycle so result reaches EX/MEM for forwarding
        // Note: Don't stall for loads here - they need different handling below
        if (ID_EX_RegWrite && !ID_EX_MemRead &&
            ((ID_EX_RD == IF_ID_RS1) || (ID_EX_RD == IF_ID_RS2)) && (ID_EX_RD != 0)) begin
            Stall = 1;
            // Don't flush ID_EX - let the producing instruction complete
            // The bubble is created by not advancing IF_ID
        end

        // Load-Use Hazard: Load in EX stage, next instruction needs that data
        // Must stall because load data won't be available until after MEM stage
        else if (ID_EX_MemRead && 
            ((ID_EX_RD == IF_ID_RS1) || (ID_EX_RD == IF_ID_RS2)) && (ID_EX_RD != 0)) begin
            Stall = 1;
        end

        // Branch Taken: Flush incorrectly fetched instructions
        if (Branch_Taken) begin
            IF_ID_Flush = 1;
            ID_EX_Flush = 1;
        end
    end
endmodule

// =========================================================
// PIPELINED RISC-V CPU
// =========================================================
module RISCV_Pipelined (
    input Clk,
    input Reset,
    output [63:0] x14_out,
    output [63:0] x30_out,
    output [63:0] x29_out,
    output [63:0] x17_out,
    output [63:0] x5_out,
    output [63:0] mem80_out
);

    // ===== STAGE 1: INSTRUCTION FETCH (IF) =====
    wire [63:0] PC, NextPC, PCPlus4;
    wire [31:0] IF_Instr;
    wire Stall, IF_ID_Flush;  // Declare early for PC control

    // PC advances only when NOT stalled
    // During load-use hazards, stall=1 holds PC; during branch flush, stall=0 allows jump
    wire [63:0] PC_Input = !Stall ? NextPC : PC;

    PC_Reg pc(.Clk(Clk), .Reset(Reset), .NextPC(PC_Input), .PC(PC));
    assign PCPlus4 = PC + 64'd4;
    InstMem imem(.Addr(PC), .Instruction(IF_Instr));

    // ===== IF/ID PIPELINE REGISTER =====
    wire [63:0] IFID_PC;
    wire [31:0] IFID_Instr;

    PipelineReg_IFID if_id(
        .Clk(Clk), .Reset(Reset), .Stall(Stall), .Flush(IF_ID_Flush),
        .PC_in(PC), .Instr_in(IF_Instr),
        .PC_out(IFID_PC), .Instr_out(IFID_Instr)
    );

    // ===== STAGE 2: INSTRUCTION DECODE (ID) =====
    wire [6:0] opcode = IFID_Instr[6:0];
    wire [4:0] rd     = IFID_Instr[11:7];
    wire [2:0] funct3 = IFID_Instr[14:12];
    wire [4:0] rs1    = IFID_Instr[19:15];
    wire [4:0] rs2    = IFID_Instr[24:20];
    wire [6:0] funct7 = IFID_Instr[31:25];

    wire ID_RegWrite, ID_MemWrite, ID_MemRead, ID_ALUSrc, ID_MemToReg, ID_Branch;
    wire [3:0] ID_ALUControl;

    ControlUnit ctrl(
        .Opcode(opcode), .Funct3(funct3), .Funct7(funct7),
        .RegWrite(ID_RegWrite), .MemWrite(ID_MemWrite), .MemRead(ID_MemRead),
        .ALUSrc(ID_ALUSrc), .MemToReg(ID_MemToReg), .Branch(ID_Branch),
        .ALUControl(ID_ALUControl)
    );

    wire [63:0] ID_RD1, ID_RD2;
    RegisterFile rf(
        .Clk(Clk), .RegWrite(MEMWB_RegWrite), .ReadReg1(rs1), .ReadReg2(rs2),
        .WriteReg(MEMWB_RD), .WriteData(WB_WriteData),
        .ReadData1(ID_RD1), .ReadData2(ID_RD2)
    );

    wire [63:0] ID_Imm;
    ImmGen imm(.Instruction(IFID_Instr), .ImmExt(ID_Imm));

    // ===== ID/EX PIPELINE REGISTER =====
    wire IDEX_RegWrite, IDEX_MemWrite, IDEX_MemRead, IDEX_ALUSrc, IDEX_MemToReg, IDEX_Branch;
    wire [3:0] IDEX_ALUControl;
    wire [63:0] IDEX_PC, IDEX_RD1, IDEX_RD2, IDEX_Imm;
    wire [4:0] IDEX_RS1, IDEX_RS2, IDEX_RD;
    wire [2:0] IDEX_Funct3;
    wire ID_EX_Flush;

    PipelineReg_IDEX id_ex(
        .Clk(Clk), .Reset(Reset), .Flush(ID_EX_Flush),
        .RegWrite_in(ID_RegWrite), .MemWrite_in(ID_MemWrite), .MemRead_in(ID_MemRead),
        .ALUSrc_in(ID_ALUSrc), .MemToReg_in(ID_MemToReg), .Branch_in(ID_Branch),
        .ALUControl_in(ID_ALUControl),
        .PC_in(IFID_PC), .RD1_in(ID_RD1), .RD2_in(ID_RD2), .Imm_in(ID_Imm),
        .RS1_in(rs1), .RS2_in(rs2), .RD_in(rd), .Funct3_in(funct3),
        .RegWrite_out(IDEX_RegWrite), .MemWrite_out(IDEX_MemWrite), .MemRead_out(IDEX_MemRead),
        .ALUSrc_out(IDEX_ALUSrc), .MemToReg_out(IDEX_MemToReg), .Branch_out(IDEX_Branch),
        .ALUControl_out(IDEX_ALUControl),
        .PC_out(IDEX_PC), .RD1_out(IDEX_RD1), .RD2_out(IDEX_RD2), .Imm_out(IDEX_Imm),
        .RS1_out(IDEX_RS1), .RS2_out(IDEX_RS2), .RD_out(IDEX_RD), .Funct3_out(IDEX_Funct3)
    );

    // ===== FORWARDING UNIT & DATA PATH MUXING =====
    // The Forwarding Unit detects RAW (Read-After-Write) hazards and selects
    // the most recent value for ALU operands from EX/MEM and MEM/WB stages
    wire [1:0] ForwardA, ForwardB;
    wire [63:0] EX_ALU_A, EX_ALU_B, EX_ALUResult;
    wire EX_Zero, EX_Less;

    // Forward declarations for wires needed by ForwardingUnit
    wire EXMEM_RegWrite;
    wire [4:0] EXMEM_RD;
    wire MEMWB_RegWrite;
    wire [4:0] MEMWB_RD;
    wire [63:0] EXMEM_ALUResult;
    wire [63:0] WB_WriteData;

    ForwardingUnit fwd(
        .ID_EX_RS1(IDEX_RS1), .ID_EX_RS2(IDEX_RS2),
        .EX_MEM_RD(EXMEM_RD), .MEM_WB_RD(MEMWB_RD),
        .EX_MEM_RegWrite(EXMEM_RegWrite), .MEM_WB_RegWrite(MEMWB_RegWrite),
        .ForwardA(ForwardA), .ForwardB(ForwardB)
    );

    // Mux for ALU input A based on forwarding signal
    // Priority: EX/MEM (2'b10) > MEM/WB (2'b01) > ID/EX original (2'b00)
    assign EX_ALU_A = (ForwardA == 2'b10) ? EXMEM_ALUResult :
                      (ForwardA == 2'b01) ? WB_WriteData :
                      IDEX_RD1;

    // Mux for ALU input B based on forwarding signal
    // Priority: EX/MEM (2'b10) > MEM/WB (2'b01) > ID/EX original (2'b00)
    assign EX_ALU_B = (ForwardB == 2'b10) ? EXMEM_ALUResult :
                      (ForwardB == 2'b01) ? WB_WriteData :
                      IDEX_RD2;

    // Select between immediate (I-type, Load, Store) or register value (R-type)
    wire [63:0] ALU_Input_B = IDEX_ALUSrc ? IDEX_Imm : EX_ALU_B;

    ALU alu(
        .A(EX_ALU_A), .B(ALU_Input_B), .ALUControl(IDEX_ALUControl),
        .Result(EX_ALUResult), .Zero(EX_Zero), .Less(EX_Less)
    );

    // Branch target calculation
    wire Branch_Taken = IDEX_Branch && (
        (IDEX_Funct3 == 3'b000 && EX_Zero) ||  // beq
        (IDEX_Funct3 == 3'b100 && EX_Less)     // blt
    );

    wire [63:0] EX_PC_Branch = IDEX_PC + (IDEX_Imm << 1);

    // ===== EX/MEM PIPELINE REGISTER =====
    wire EXMEM_MemWrite, EXMEM_MemRead, EXMEM_MemToReg, EXMEM_Branch;
    wire [63:0] EXMEM_PC, EXMEM_Imm;
    wire [63:0] EXMEM_RD2;

    PipelineReg_EXMEM ex_mem(
        .Clk(Clk), .Reset(Reset),
        .RegWrite_in(IDEX_RegWrite), .MemWrite_in(IDEX_MemWrite), .MemRead_in(IDEX_MemRead),
        .MemToReg_in(IDEX_MemToReg), .Branch_in(IDEX_Branch),
        .ALUResult_in(EX_ALUResult), .RD2_in(EX_ALU_B), .RD_in(IDEX_RD),
        .PC_in(IDEX_PC), .Imm_in(IDEX_Imm),
        .RegWrite_out(EXMEM_RegWrite), .MemWrite_out(EXMEM_MemWrite), .MemRead_out(EXMEM_MemRead),
        .MemToReg_out(EXMEM_MemToReg), .Branch_out(EXMEM_Branch),
        .ALUResult_out(EXMEM_ALUResult), .RD2_out(EXMEM_RD2), .RD_out(EXMEM_RD),
        .PC_out(EXMEM_PC), .Imm_out(EXMEM_Imm)
    );

    // ===== STAGE 4: MEMORY ACCESS (MEM) =====
    wire [63:0] MEM_ReadData;
    DataMem dm(
        .Clk(Clk), .Address(EXMEM_ALUResult), .WriteData(EXMEM_RD2),
        .MemRead(EXMEM_MemRead), .MemWrite(EXMEM_MemWrite),
        .ReadData(MEM_ReadData)
    );

    // ===== MEM/WB PIPELINE REGISTER =====
    wire MEMWB_MemToReg;
    wire [63:0] MEMWB_MemData, MEMWB_ALUResult;

    PipelineReg_MEMWB mem_wb(
        .Clk(Clk), .Reset(Reset),
        .RegWrite_in(EXMEM_RegWrite), .MemToReg_in(EXMEM_MemToReg),
        .MemReadData_in(MEM_ReadData), .ALUResult_in(EXMEM_ALUResult), .RD_in(EXMEM_RD),
        .RegWrite_out(MEMWB_RegWrite), .MemToReg_out(MEMWB_MemToReg),
        .MemReadData_out(MEMWB_MemData), .ALUResult_out(MEMWB_ALUResult), .RD_out(MEMWB_RD)
    );

    // ===== STAGE 5: WRITE BACK (WB) =====
    assign WB_WriteData = MEMWB_MemToReg ? MEMWB_MemData : MEMWB_ALUResult;

    // ===== HAZARD DETECTION & CONTROL =====
    HazardDetectionUnit hazard(
        .IF_ID_RS1(rs1), .IF_ID_RS2(rs2),
        .ID_EX_RD(IDEX_RD),
        .ID_EX_RegWrite(IDEX_RegWrite),
        .ID_EX_MemRead(IDEX_MemRead),
        .Branch_Taken(Branch_Taken),
        .Stall(Stall), .IF_ID_Flush(IF_ID_Flush), .ID_EX_Flush(ID_EX_Flush)
    );

    // PC mux for branch
    assign NextPC = Branch_Taken ? EX_PC_Branch : PCPlus4;

    // ===== OUTPUT ASSIGNMENTS =====
    assign x14_out = rf.regs[14];
    assign x30_out = rf.regs[30];
    assign x29_out = rf.regs[29];
    assign x17_out = rf.regs[17];
    assign x5_out  = rf.regs[5];
    assign mem80_out = dm.mem[10]; // address 80/8 = 10

endmodule

