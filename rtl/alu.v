`timescale 1ns/1ps

module alu (
  input wire [7:0] AC, MDR,
  input wire [2:0] alu_select,
  output wire Z, N,
  output reg [7:0] out
);

`include "constants.vh"

always @(*) begin
    case (alu_select)
        ALU_LDA: out = MDR;
        ALU_ADD: out = AC + MDR;
        ALU_OR:  out = AC | MDR;
        ALU_AND: out = AC & MDR;
        ALU_NOT: out = ~AC;
        ALU_SUB: out = AC - MDR;
        default: out = AC;
    endcase
end

  assign Z = (AC == 8'd0);
  assign N = AC[7];

endmodule
