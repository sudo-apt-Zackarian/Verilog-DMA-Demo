`timescale 1ns/1ns

//TOP MODULE INSTANTIATES AND CONNECTS THE MEMORY BLOCKS AND CONTROLLER TOGETHER

module DMA_TOP #(parameter WIDTH = 8, DEPTH = 32)
(
    input clk, rst_n,
    input DMA_en, direction,

    input [$clog2(DEPTH)-1:0] src_addr, dest_addr,
    input [$clog2(DEPTH):0] transfer_len,

    output DMA_BUSY, DMA_DONE, DMA_ERR
);

//INTERNAL SHARED DATA BUS
wire [WIDTH-1:0] data_bus;

//RAM BLK 0 CONTROL
wire [$clog2(DEPTH)-1:0] addr_0;
wire CS_0, OE_0, WS_0;

//RAM BLK 1 CONTROL
wire [$clog2(DEPTH)-1:0] addr_1;
wire CS_1, OE_1, WS_1;


// DMA CONTROLLER
DMA_Controller #(
    .WIDTH(WIDTH),
    .DEPTH(DEPTH)
) DMA_CTRL (
    .clk(clk),
    .rst_n(rst_n),
    .DMA_en(DMA_en),
    .direction(direction),
    .src_addr(src_addr),
    .dest_addr(dest_addr),
    .transfer_len(transfer_len),
    .data_bus(data_bus),
    .addr_0(addr_0),
    .CS_0(CS_0),
    .OE_0(OE_0),
    .WS_0(WS_0),
    .addr_1(addr_1),
    .CS_1(CS_1),
    .OE_1(OE_1),
    .WS_1(WS_1),
    .DMA_BUSY(DMA_BUSY),
    .DMA_DONE(DMA_DONE),
    .DMA_ERR(DMA_ERR)
);


// RAM BLK 0
DMA_RAM #(
    .WIDTH(WIDTH),
    .DEPTH(DEPTH)
) RAM_BLK_0 (
    .io_line(data_bus),
    .WS(WS_0),
    .CS(CS_0),
    .OE(OE_0),
    .addr(addr_0)
);


// RAM BLK 1

DMA_RAM #(
    .WIDTH(WIDTH),
    .DEPTH(DEPTH)
) RAM_BLK_1 (
    .io_line(data_bus),
    .WS(WS_1),
    .CS(CS_1),
    .OE(OE_1),
    .addr(addr_1)
);

endmodule
