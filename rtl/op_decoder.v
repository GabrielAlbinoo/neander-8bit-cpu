`timescale 1ns/1ps

module op_decoder (
    input wire z, n,
    input wire [7:0] instruction,
    output reg write_mem, write_ac, jmp, finish,
    output reg [2:0] alu_select
);

    `include "constants.vh"

    always @(*) begin
        write_mem  = 0;
        write_ac   = 0;
        jmp        = 0;
        finish     = 0;
        alu_select = 3'b111;

        case (instruction & 8'hF0)

            OP_NO_OP: begin
            end

            OP_SAVE: begin
                write_mem = 1;
            end

            OP_LOAD: begin
                write_ac   = 1;
                alu_select = ALU_LDA;
            end

            OP_ADD: begin
                write_ac   = 1;
                alu_select = ALU_ADD;
            end

            OP_OR: begin
                write_ac   = 1;
                alu_select = ALU_OR;
            end

            OP_AND: begin
                write_ac   = 1;
                alu_select = ALU_AND;
            end

            OP_NOT: begin
                write_ac   = 1;
                alu_select = ALU_NOT;
            end

            OP_SUB: begin
                write_ac   = 1;
                alu_select = ALU_SUB;
            end

            OP_JUMP: begin
                jmp = 1;
            end

            OP_JUMP_N: begin
                jmp = n;
            end

            OP_JUMP_Z: begin
                jmp = z;
            end

            OP_STOP: begin
                finish = 1;
            end

            default: begin
            end

        endcase
    end

endmodule
