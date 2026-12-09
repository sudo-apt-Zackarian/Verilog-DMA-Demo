`timescale 1ns/1ns

`define MONITOR "%d | DIR=%b | SRC=%d | DEST=%d | LEN=%d | BUSY=%b | DONE=%b | ERR=%b"


module DMA_tb;

localparam WIDTH = 8;
localparam DEPTH = 32;
localparam ADDR_WIDTH = $clog2(DEPTH);

reg [ADDR_WIDTH-1:0] src_addr, dest_addr;
reg [ADDR_WIDTH:0] transfer_len;

wire DMA_BUSY,DMA_DONE, DMA_ERR;

integer i,j;

reg [WIDTH-1:0] expected_data;


DMA_TOP #(.WIDTH(WIDTH), .DEPTH(DEPTH)
) DUT (.clk(clk), .rst_n(rst_n), .DMA_en(DMA_en), .direction(direction), .src_addr(src_addr), .dest_addr(dest_addr), 
.transfer_len(transfer_len), .DMA_BUSY(DMA_BUSY), .DMA_DONE(DMA_DONE).DMA_ERR(DMA_ERR));

initial begin
	$monitor(`MONITOR,clk,direction,src_addr,dest_addr,transfer_len,DMA_BUSY,DMA_DONE,DMA_ERR);
	clk = 0;
	forever #5 clk = ~clk;
end


//init RAM blocks
inital begin
	for (i = 0; i < DEPTH;	i = i + 1) begin
		DUT.RAM_BLK_0.memory[i] = 0;
		DUT.RAM_BLK_1.memory[i] = 0;
	end
end

task RESET;
	begin
	rst_n = 0;
	DMA_en = 0;
	direction = 0;
	src_addr = 0;
	dest_addr = 0;
	transfer_len = 0; 
	
	//repeat POSEDGE 3 times?
	@posedge(clk);
	@posedge(clk);
	@posedge(clk);
	
	@(negedge clk);
	rst_n = 1;
	end
endtask

task DMA_TRANS;
	input integer dir,src,dest,len;
	begin
		for(j = 0; j < len; j = j + 1)
		begin
			if(dir == 0) begin
				DUT.RAM_BLK_0.memory[src+j] = 8'h00+j;
				DUT.RAM_BLK_1.memory[dest+j] = 0;
			end
			
			else begin
				DUT.RAM_BLK_1.memory[src+j] = 8'h10+j;
				DUT.RAM_BLK_0.memory[dest+j] = 0;
			end
		
		end
		
		@(negedge clk);
		direction = dir;
		src_addr = src;
		dest_addr = dest;
		transfer_len = len;
		DMA_en = 1;
		
		
		
		@(negedge clk)
		DMA_en = 0;
		
		wait (DMA_DONE || !DMA_ERR);
		
		if (DMA_DONE || !DMA_ERR) begin
			for (j = 0; j < len; j = j+1) begin
				if (dir == 0) begin
					expected_data  = 8'h00 + j;
					if (DUT.RAM_BLK_1.memory[dest+j] != expected_data;
						$display("DATA ERROR at addr %d", dest+j);
					end
					
				else
					expected_data = 8'h10 + j;
					if (DUT.RAM_BLK_0.memory[dest+j] != expected_data;
						$display("DATA ERROR at addr %d",dest+j);
					end
				end
			end
		endtask
		
task INVALID_TRANS;
input integer src,dest,len;

begin 
	@(negedge clk);
	src_addr = src;
	dest_addr = dest;
	transfer_len = len;
	DMA_en = 1;
	
	@(negedge clk);
	DMA_en = 0;
	
	wait DMA_ERR;
	@(negedge clk);
end
endtask;


inital begin
	RESET;
	
	DMA_TRANS(0,0,0,4);
	DMA_TRANS(1,0,0,4);
	DMA_TRANS(0,5,10,6);
	DMA_TRANS(1,15,18,3);
	DMA_TRANS(0,0,0,32);
	INVALID_TRANS(0,0,0);
	INVALID_TRANS(0,30,4);
	$finish;
  end 
endmodule 
