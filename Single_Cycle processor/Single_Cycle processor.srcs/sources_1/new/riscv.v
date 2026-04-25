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
// TASK 6 - Top-Level Single-Cycle CPU
// =========================================================
module RISCV_Single (
    input Clk,
    input Reset,
    output [63:0] x14_out,
    output [63:0] x30_out,
    output [63:0] x29_out,
    output [63:0] x17_out,
    output [63:0] x5_out,
    output [63:0] mem80_out
);
    wire [63:0] PC, NextPC, PCPlus4;
    wire [31:0] Instruction;
    wire [6:0] Opcode;
    wire [4:0] rd, rs1, rs2;
    wire [2:0] Funct3;
    wire [6:0] Funct7;
    wire RegWrite, MemWrite, MemRead, ALUSrc, MemToReg, Branch;
    wire [3:0] ALUControl;
    wire [63:0] ReadData1, ReadData2, ImmExt, ALU_B, ALUResult, MemData, WriteBackData;
    wire Zero, Less;

    assign Opcode = Instruction[6:0];
    assign rd     = Instruction[11:7];
    assign Funct3 = Instruction[14:12];
    assign rs1    = Instruction[19:15];
    assign rs2    = Instruction[24:20];
    assign Funct7 = Instruction[31:25];

    PC_Reg pc(.Clk(Clk), .Reset(Reset), .NextPC(NextPC), .PC(PC));
    assign PCPlus4 = PC + 64'd4;

    InstMem imem(.Addr(PC), .Instruction(Instruction));

    ControlUnit ctrl(.Opcode(Opcode), .Funct3(Funct3), .Funct7(Funct7),
                     .RegWrite(RegWrite), .MemWrite(MemWrite), .MemRead(MemRead),
                     .ALUSrc(ALUSrc), .MemToReg(MemToReg), .Branch(Branch),
                     .ALUControl(ALUControl));

    RegisterFile rf(.Clk(Clk), .RegWrite(RegWrite), .ReadReg1(rs1), .ReadReg2(rs2),
                    .WriteReg(rd), .WriteData(WriteBackData),
                    .ReadData1(ReadData1), .ReadData2(ReadData2));

    ImmGen imm(.Instruction(Instruction), .ImmExt(ImmExt));

    assign ALU_B = ALUSrc ? ImmExt : ReadData2;

    ALU alu(.A(ReadData1), .B(ALU_B), .ALUControl(ALUControl),
            .Result(ALUResult), .Zero(Zero), .Less(Less));

    DataMem dm(.Clk(Clk), .Address(ALUResult), .WriteData(ReadData2),
               .MemRead(MemRead), .MemWrite(MemWrite), .ReadData(MemData));

    assign WriteBackData = MemToReg ? MemData : ALUResult;

    wire BranchTaken = Branch && ((Funct3 == 3'b000 && Zero) || (Funct3 == 3'b100 && Less));
    wire [63:0] PC_Branch = PC + (ImmExt << 1);
    assign NextPC = BranchTaken ? PC_Branch : PCPlus4;

    assign x14_out = rf.regs[14];
    assign x30_out = rf.regs[30];
    assign x29_out = rf.regs[29];
    assign x17_out = rf.regs[17];
    assign x5_out  = rf.regs[5];
    assign mem80_out = dm.mem[10];
endmodule


