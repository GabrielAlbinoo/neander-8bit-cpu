`timescale 1ns/1ps

module memory (
    input wire write,
    input wire clk,
    input wire [7:0] address,
    input wire [7:0] data,
    output wire [7:0] out
);
`ifdef XILINX_BRAM
    wire mem_clk = ~clk;
    neander_bram bram_inst (
        .clka  (mem_clk),
        .wea   (write),
        .addra (address),
        .dina  (data),
        .douta (out)
    );
`else
    reg [7:0] ram [0:255];
    reg [7:0] read_data;
    assign out = read_data;

`ifndef SYNTHESIS
    task load_image(input [8*256-1:0] path);
        integer i, fd;
        begin
            fd = $fopen(path, "r");
            if (!fd) begin
`ifdef __ICARUS__
                $display("FAIL  Cannot open memory image %0s", path);
                $finish_and_return(1);
`else
                $fatal(1, "Cannot open memory image %0s", path);
`endif
            end
            $fclose(fd);
            for (i = 0; i < 256; i = i + 1)
                ram[i] = 8'h00;
            $readmemh(path, ram);
        end
    endtask
`endif

    always @(negedge clk) begin
        if (write) ram[address] <= data;
        read_data <= write ? data : ram[address];
    end
`endif
endmodule
