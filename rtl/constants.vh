localparam OP_NO_OP  = 8'h00,
           OP_SAVE   = 8'h10,
           OP_LOAD   = 8'h20,
           OP_ADD    = 8'h30,
           OP_OR     = 8'h40,
           OP_AND    = 8'h50,
           OP_NOT    = 8'h60,
           OP_SUB    = 8'hB0,
           OP_JUMP   = 8'h80,
           OP_JUMP_N = 8'h90,
           OP_JUMP_Z = 8'hA0,
           OP_STOP   = 8'hF0;

localparam [2:0]
    ALU_LDA = 3'b000,
    ALU_ADD = 3'b001,
    ALU_OR  = 3'b010,
    ALU_AND = 3'b011,
    ALU_NOT = 3'b100,
    ALU_SUB = 3'b101;

localparam  FETCH_OPCODE  = 3'd0,
            FETCH_OPERAND = 3'd1,
            DECODE = 3'd2,
            EXECUTE = 3'd3,
            STATE_END = 3'd4;
