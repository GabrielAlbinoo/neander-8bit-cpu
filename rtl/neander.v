`timescale 1ns/1ps

module neander (
    input  wire       clk,
    input  wire       rst,
    output wire       halt,
    output wire [7:0] ac_out,
    output wire [7:0] pc_out,
    output wire [7:0] mem_data_out,
    output wire [7:0] ir_out,
    output wire [2:0] state_out,
    output wire [7:0] mem_addr_out,
    output wire [7:0] operand_addr_out
);
    `include "constants.vh"

    reg [7:0] ac, pc, ir, operand_addr, mem_addr;
    reg [2:0] state = FETCH_OPCODE;

    wire [7:0] alu_out, mem_out;
    wire [2:0] alu_select;
    wire write_request, write_ac, jump, finish;
    wire zero, negative;

    function has_operand;
        input [7:0] opcode;
        begin
            has_operand = opcode != OP_NO_OP &&
                          opcode != OP_STOP  &&
                          opcode != OP_NOT;
        end
    endfunction

    assign halt             = (state == STATE_END);
    assign ac_out           = ac;
    assign pc_out           = pc;
    assign mem_data_out     = mem_out;
    assign ir_out           = ir;
    assign state_out        = state;
    assign mem_addr_out     = mem_addr;
    assign operand_addr_out = operand_addr;

    op_decoder decoder (
        .z           (zero),
        .n           (negative),
        .instruction (ir),
        .write_mem   (write_request),
        .write_ac    (write_ac),
        .jmp         (jump),
        .alu_select  (alu_select),
        .finish      (finish)
    );

    alu alu (
        .AC         (ac),
        .MDR        (mem_out),
        .alu_select (alu_select),
        .Z          (zero),
        .N          (negative),
        .out        (alu_out)
    );

    memory memory (
        .clk     (clk),
        .write   ((state == EXECUTE) && write_request),
        .address (mem_addr),
        .data    (ac),
        .out     (mem_out)
    );

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= FETCH_OPCODE;
            pc           <= 8'h00;
            ac           <= 8'h00;
            ir           <= 8'h00;
            operand_addr <= 8'h00;
            mem_addr     <= 8'h00;
        end else begin
            case (state)
                FETCH_OPCODE: begin
                    mem_addr <= pc;
                    pc       <= pc + 8'd1;
                    state    <= FETCH_OPERAND;
                end

                FETCH_OPERAND: begin
                    ir <= mem_out;
                    if (has_operand(mem_out)) begin
                        mem_addr <= pc;
                        pc       <= pc + 8'd1;
                    end
                    state <= DECODE;
                end

                DECODE: begin
                    if (has_operand(ir)) begin
                        operand_addr <= mem_out;
                        mem_addr     <= mem_out;
                    end
                    state <= EXECUTE;
                end

                EXECUTE: begin
                    if (write_ac) ac <= alu_out;
                    if (jump)     pc <= operand_addr;
                    state <= finish ? STATE_END : FETCH_OPCODE;
                end

                STATE_END: state <= STATE_END;
                default:   state <= FETCH_OPCODE;
            endcase
        end
    end
endmodule
