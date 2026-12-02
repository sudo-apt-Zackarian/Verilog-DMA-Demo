`timescale 1ns/1ns

//PARAMETERIZED DMA RAM MODULE
//RECONFIGURABLE DATA WIDTH AND DEPTH

module DMA_RAM #(parameter WIDTH = 8, parameter DEPTH = 32) (
  inout [WIDTH-1:0] io_line, 
  input WS,CS,OE, 
  input[($clog2(DEPTH) - 1):0] addr
);

reg [WIDTH-1:0] memory [0:DEPTH-1];

//WRITE OPERATION
//WRITES DATA FROM THE SHARED DATA BUS INTO MEM ON RISING EDGE OF 
//WS WHEN RAM SELECTED AND OUTPUT ENABLE IS LOW
always @(posedge WS)
  if (!CS && !OE)
    memory[addr] <= io_line;

//READ OPERATION 
//READ CONTENT OF MEMORY LOCATION ONTO IO_LINE WITH OUTPUT ENABLED
//AND CHIP SELECTED OTHERWISE RELEASE DATA LINE GO HIGH Z
assign io_line = (OE && !CS) ? memory[addr] : {WIDTH{1'bz}};
endmodule
