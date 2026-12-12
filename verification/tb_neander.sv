`timescale 1ns/1ps

module tb_neander;
    `include "constants.vh"

    localparam integer CLOCK_PERIOD_NS = 20;
    localparam integer MAX_CYCLES = 1000;
    localparam integer MULTIPLY = 0;
    localparam integer MATRIX = 1;
    localparam integer MATRIX_LOOP = 2;

    reg clk = 1'b0;
    reg rst = 1'b1;
    wire halt;
    wire [2:0] state;
    wire [7:0] ac, pc, ir, address, data;
    reg [7:0] stored [0:255];
    integer selected;

    neander dut (
        .clk              (clk),
        .rst              (rst),
        .halt             (halt),
        .ac_out           (ac),
        .pc_out           (pc),
        .ir_out           (ir),
        .state_out        (state),
        .mem_addr_out     (address),
        .mem_data_out     (data),
        .operand_addr_out ()
    );

    always #(CLOCK_PERIOD_NS / 2) clk = ~clk;

    task automatic fail(input [511:0] reason);
        begin
`ifdef __ICARUS__
            $display("FAIL  %0s  PC=%02h AC=%02h IR=%02h addr=%02h", reason, pc, ac, ir, address);
            $finish_and_return(1);
`else
            $fatal(1, "%s", reason);
`endif
        end
    endtask

    task automatic check_store(input [7:0] addr, input [7:0] expected);
        if (stored[addr] !== expected) begin
            $display("Store at 0x%02h: expected %02h, observed %02h", addr, expected, stored[addr]);
            fail("Incorrect result in memory");
        end
    endtask

    task automatic run_program(
        input integer id,
        input integer expected_cycles,
        input [7:0] expected_pc,
        input [7:0] expected_ac
    );
        integer cycles, i;
        begin
            rst = 1'b1;
            repeat (2) @(posedge clk);
            #1;
            if ({state, pc, ac, halt} !== {FETCH_OPCODE, 8'h00, 8'h00, 1'b0})
                fail("Invalid reset state");

            for (i = 0; i < 256; i = i + 1)
                stored[i] = 8'hxx;

`ifndef XILINX_BRAM
            case (id)
                MULTIPLY:    dut.memory.load_image("programs/multiplication/multiply_9x5.mem");
                MATRIX:      dut.memory.load_image("programs/matrix_subtraction/matrix.mem");
                MATRIX_LOOP: dut.memory.load_image("programs/matrix_subtraction/matrix_loop.mem");
            endcase
`endif

            @(negedge clk);
            #1 rst = 1'b0;
            cycles = 0;
            while (halt !== 1'b1 && cycles < MAX_CYCLES) begin
                @(negedge clk);
                #1;
                cycles = cycles + 1;
                if (state === EXECUTE && ir === OP_SAVE) begin
                    if (data !== ac)
                        fail("Write data differs from the accumulator");
                    stored[address] = data;
                end
            end

            if (halt !== 1'b1)
                fail("Timeout waiting for HLT");
            if (state !== STATE_END || ir !== OP_STOP || cycles != expected_cycles) begin
                $display("Expected halt at cycle %0d, observed %0d", expected_cycles, cycles);
                fail("Unexpected halt");
            end
            if (pc !== expected_pc || ac !== expected_ac) begin
                $display("Expected PC=%02h AC=%02h", expected_pc, expected_ac);
                fail("Incorrect final register values");
            end

            if (id == MULTIPLY) begin
                check_store(8'h82, 8'd45);
            end else begin
                check_store(8'ha0,  8'd6);
                check_store(8'ha1,  8'd2);
                check_store(8'ha2,  8'd2);
                check_store(8'ha3, -8'd1);
                check_store(8'ha4,  8'd5);
                check_store(8'ha5,  8'd5);
                check_store(8'ha6,  8'd5);
                check_store(8'ha7, -8'd4);
                check_store(8'ha8, -8'd2);
            end

            repeat (2) begin
                @(negedge clk);
                if ({halt, state, pc, ac} !== {1'b1, STATE_END, expected_pc, expected_ac})
                    fail("CPU state changed after HLT");
            end
            $display("PASS  program=%0d  cycles=%0d  time=%0d ns  PC=%02h  AC=%02h",
                     id, cycles, cycles * CLOCK_PERIOD_NS, pc, ac);
        end
    endtask

    initial begin
        if ($test$plusargs("trace")) begin
            $dumpfile("neander.vcd");
            $dumpvars(0, tb_neander);
        end

        if (!$value$plusargs("program=%d", selected))
`ifdef XILINX_BRAM
            selected = MULTIPLY;
`else
            selected = -1;
`endif

        if (selected < -1 || selected > MATRIX_LOOP)
            fail("Use +program=0, +program=1 or +program=2");
`ifdef XILINX_BRAM
        if (selected == -1)
            fail("Select the program loaded in BRAM");
`endif
        if (selected == -1 || selected == MULTIPLY)
            run_program(MULTIPLY, 164, 8'h13, 8'h2d);
        if (selected == -1 || selected == MATRIX)
            run_program(MATRIX, 112, 8'h37, 8'hfe);
        if (selected == -1 || selected == MATRIX_LOOP)
            run_program(MATRIX_LOOP, 648, 8'h27, 8'hff);
        $finish;
    end
endmodule
