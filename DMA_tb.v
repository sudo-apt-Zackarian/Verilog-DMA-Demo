`timescale 1ns/1ns

`define MONITOR "%0t | DIR=%b | SRC=%d | DEST=%d | LEN=%d | BUSY=%b | DONE=%b | ERR=%b"
//TESTBENCH FOR THE TOP FILE
module DMA_tb;

localparam WIDTH = 8;
localparam DEPTH = 32;
localparam ADDR_WIDTH = $clog2(DEPTH);

reg [ADDR_WIDTH-1:0] src_addr, dest_addr;
reg [ADDR_WIDTH:0] transfer_len;

wire DMA_BUSY,DMA_DONE, DMA_ERR;

integer i,j,z;

reg [WIDTH-1:0] expected_data;
reg clk, rst_n, DMA_en, direction;


//INSTANTIATE THE TOP FILE
DMA_TOP #(.WIDTH(WIDTH), .DEPTH(DEPTH)
) DUT (.clk(clk), .rst_n(rst_n), .DMA_en(DMA_en), .direction(direction), .src_addr(src_addr), .dest_addr(dest_addr), 
.transfer_len(transfer_len), .DMA_BUSY(DMA_BUSY), .DMA_DONE(DMA_DONE), .DMA_ERR(DMA_ERR));


//SET UP CLK AND MONITOR
initial begin
	$monitor(`MONITOR,$time,direction,src_addr,dest_addr,transfer_len,DMA_BUSY,DMA_DONE,DMA_ERR);
	clk = 0;
	forever #5 clk = ~clk;
end


//RAM INIT
initial begin
	for (i = 0; i < DEPTH;	i = i + 1) begin
		DUT.RAM_BLK_0.memory[i] = 0;
		DUT.RAM_BLK_1.memory[i] = 0;
	end
end

//RESET TASK
task RESET;
	begin
	$display("RESET");
	rst_n = 0;
	DMA_en = 0;
	direction = 0;
	src_addr = 0;
	dest_addr = 0;
	transfer_len = 0; 
	
	
	@(posedge clk);
	@(posedge clk);
	@(posedge clk);
	
	@(negedge clk);
	rst_n = 1;
	$display("RESET DONE");
	end
endtask

//INITIALIZE BOTH MEMORY BLOCKS WITH UNIQUE VALUES SO AS 
//ITS EASY TO DISCERN WHICH WAY DATA GOES
task INIT_MEM;
    	begin
        for (i = 0; i < DEPTH; i = i + 1) begin
            DUT.RAM_BLK_0.memory[i] = 8'h00 + i;   
            DUT.RAM_BLK_1.memory[i] = 8'h10 + i; 
        end
    end
endtask


//DMA TRANSFER DATA TASK
task DMA_TRANS;
	input integer dir,src,dest,len;
	begin
		
		$display("TRANS TEST dir = %d, src = %d, dest = %d, len = %d",dir,src,dest,len);
		INIT_MEM;
		
		@(negedge clk);
		direction = dir;
		src_addr = src;
		dest_addr = dest;
		transfer_len = len;
		DMA_en = 1;

		@(negedge clk)
		DMA_en = 0;
		
		wait (DMA_DONE || DMA_ERR);
		//ERROR CHECK
		if (DMA_DONE) begin
			for (j = 0; j < len; j = j+1) begin
				if (dir == 0) begin
					expected_data  = 8'h00 + src + j;
					if (DUT.RAM_BLK_1.memory[dest+j] != expected_data) begin
						$display("DATA ERROR at addr %d", dest+j);
					end
				end
				else begin
					expected_data = 8'h10 + src + j;
					if (DUT.RAM_BLK_0.memory[dest+j] != expected_data) begin
						$display("DATA ERROR at addr %d",dest+j);
					end
				end
			end
		end
	end
endtask
		
//TASK SENDS INVALID TRANSFER TO ENSURE FLAGS GO OFF
task INVALID_TRANS;
input integer dir,src,dest,len;

begin 
	$display("INVALID TEST src = %d, dest =%d, len = %d", src,dest,len);
	@(negedge clk);
	direction = dir;
	src_addr = src;
	dest_addr = dest;
	transfer_len = len;
	DMA_en = 1;
	
	@(negedge clk);
	DMA_en = 0;
	
	wait (DMA_ERR);
	@(negedge clk);
end
endtask

task DUMP;
//DISPLAY ALL CONTENT OF MEMORY BLOCKS
	begin
	$display("DUMP");
	for (z = 0; z < DEPTH; z = z + 1)
		$display("%d | RAM_0: %d | RAM_1: %d",z,DUT.RAM_BLK_0.memory[z],DUT.RAM_BLK_1.memory[z]);
	end
endtask


initial begin
	$vcdpluson;
	RESET;
	
	DMA_TRANS(0,0,0,4);
	DUMP;
	DMA_TRANS(1,0,0,4);
	DUMP;
	DMA_TRANS(0,5,10,6);
	DUMP;
	DMA_TRANS(1,15,18,3);
	DUMP;
	DMA_TRANS(0,0,0,32);
	DUMP;
	DMA_TRANS(1,0,0,32);
	DUMP;
	DMA_TRANS(0,0,0,1);
	DUMP;
	DMA_TRANS(1,31,31,1);
	DUMP;
	DMA_TRANS(0,28,28,4);
	DUMP;
	INVALID_TRANS(0,0,0,0);
	INVALID_TRANS(1,0,30,4);
	$finish;
end
endmodule
