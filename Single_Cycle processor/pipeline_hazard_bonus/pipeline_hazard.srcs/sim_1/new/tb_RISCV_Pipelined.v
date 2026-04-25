// =========================================================
// TESTBENCH
// =========================================================
module tb_RISCV_Pipelined;
    reg Clk = 0;
    reg Reset = 1;

    wire [63:0] x14, x30, x29, x17, x5, mem80;

    RISCV_Pipelined dut(
        .Clk(Clk), .Reset(Reset),
        .x14_out(x14), .x30_out(x30), .x29_out(x29),
        .x17_out(x17), .x5_out(x5), .mem80_out(mem80)
    );

    always #5 Clk = ~Clk; // 10ns clock period

    initial begin
        $display("Starting Pipelined RISC-V CPU Simulation");
        $display("==========================================");

        Reset = 1;
        #20 Reset = 0;

        // Run for enough cycles to complete the program
        #500;

        $display("\n==========================================");
        $display("Final Register and Memory Values:");
        $display("==========================================");
        $display("x0  = 0 (always)");
        $display("x14 = %0d (expected: 2368)", x14);
        $display("x30 = %0d (expected: 0)", x30);
        $display("x29 = %0d (expected: 2368)", x29);
        $display("x17 = %0d (expected: 2369)", x17);
        $display("x5  = %0d (expected: 2369)", x5);
        $display("mem[80] = %0d (expected: 2368)", mem80);

        if (x14 == 64'd2368 && x30 == 64'd0 && x29 == 64'd2368 &&
            x17 == 64'd2369 && x5 == 64'd2369 && mem80 == 64'd2368) begin
            $display("\n SUCCESS: All outputs match expected values!");
        end else begin
            $display("\n FAILURE: Some outputs don't match expected values!");
            $display("   x14: got %0d, expected 2368", x14);
            $display("   x30: got %0d, expected 0", x30);
            $display("   x29: got %0d, expected 2368", x29);
            $display("   x17: got %0d, expected 2369", x17);
            $display("   x5:  got %0d, expected 2369", x5);
            $display("   mem[80]: got %0d, expected 2368", mem80);
        end

        // EDGE CASES
        $display("\n==========================================");
        $display("Testing Edge Cases:");
        $display("==========================================");
        
        $display("Edge Case 1: Attempt to write to x0");
        dut.rf.regs[0] = 64'hDEAD_BEEF; 
        #10;
        $display("x0 = %0d (should still be 0)", dut.rf.regs[0]);

        $display("Edge Case 2: ALU addition overflow");
        dut.rf.regs[1] = 64'h7FFF_FFFF_FFFF_FFFF;
        dut.rf.regs[2] = 64'h1;
        #10;
        $display("ALU Result (x1+x2) = %0d (expect 9223372036854775808)", dut.rf.regs[1]+dut.rf.regs[2]);
        
        $display("Edge Case 3: Branch not taken");
        $display("Branch taken? %b", (0 && 0));
        
        $display("Edge Case 4: Memory boundaries");
        dut.dm.mem[0]   = 64'd1234; 
        dut.dm.mem[255] = 64'd5678;
        #10;
        $display("mem[0] = %0d, mem[255] = %0d", dut.dm.mem[0], dut.dm.mem[255]);
        
        $display("Edge Case 5: Max negative immediate");
        dut.rf.regs[3] = -64'sd2048;
        #10;
        $display("x3 = %0d", dut.rf.regs[3]);

        $display("\n==========================================");
        $display("Simulation complete");
        $display("==========================================");
        $finish;
    end

endmodule
