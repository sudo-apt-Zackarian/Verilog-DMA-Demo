`timescale 1ns/1ns

module DMA_Controller #(parameter WIDTH = 8, DEPTH = 32)
 (
    input clk, rst_n, DMA_en, direction,
    input [$clog2(DEPTH)-1:0] src_addr, dest_addr,
    input [$clog2(DEPTH):0] transfer_len,
    inout [WIDTH-1:0] data_bus,
    output reg [$clog2(DEPTH)-1:0] addr_0,addr_1,
    output reg CS_0,OE_0,WS_0,CS_1,OE_1,WS_1,
    output reg DMA_BUSY, DMA_DONE,DMA_ERR
 );

  localparam ADDR_WIDTH = $clog2(DEPTH);

  //FSM STATES
  localparam IDLE = 3'b000;
  localparam READ = 3'b001;
  localparam CAPTURE = 3'b010;
  localparam WRITE_SETUP = 3'b011;
  localparam WRITE_STROBE = 3'b100;
  localparam ADVANCE = 3'b101;
  localparam DONE = 3'b110;
  
  reg [2:0] state;
  reg direction_reg;
  reg [ADDR_WIDTH-1:0] src_addr_reg,dest_addr_reg;
  reg [ADDR_WIDTH:0] transfer_len_reg;
  reg [WIDTH-1:0] data_buffer;
  reg [ADDR_WIDTH:0] transfer_count;
  wire [ADDR_WIDTH:0] src_end, dest_end;
  assign src_end = {1'b0,src_addr} + {transfer_len};
  assign dest_end = {1'b0,dest_addr} + {transfer_len};

  wire DMA_drive;
  assign DMA_drive = (state == WRITE_SETUP || state == WRITE_STROBE);
  assign data_bus =  DMA_drive ? data_buffer : {WIDTH{1'bz}};

  //Finite State Machine
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      direction_reg <= 0;
      src_addr_reg <= 0;
      dest_addr_reg <= 0;
      transfer_len_reg <= 0;
      transfer_count <= 0;
      data_buffer <= 0;
      DMA_BUSY <= 0;
      DMA_DONE <= 0;
      DMA_ERR <= 0;
    end
    else begin
      DMA_DONE <= 0;
      DMA_ERR <= 0;

      case (state)
        IDLE: begin
          DMA_BUSY <= 0;
          if (DMA_en) begin
            if (transfer_len == 0 || src_end > DEPTH || dest_end > DEPTH) begin
              DMA_ERR <= 1;
              state <= IDLE;
            end
            else begin
              direction_reg <= direction;
              src_addr_reg <= src_addr;
              dest_addr_reg <= dest_addr;
              transfer_len_reg <= transfer_len;
              transfer_count <= 0;
              DMA_BUSY <= 1;
              stat <= READ;
            end
          end
        end

        READ: begin
          state <= CAPTURE;
        end

        CAPTURE: begin
          data_buffer <= data_bus;
          state <= WRITE_SETUP;
        end

        WRITE SETUP: begin
          state <= WRITE_STROBE;
        end

        WRITE_STROBE: begin
          state <= ADVANCE;
        end

        ADVANCE: begin
          if (transfer_count == transfer_len_reg + 1'b1)
            state <= DONE;
          else begin
            src_addr_reg <= src_addr_reg + 1'b1;
            dest_addr_reg <= dest_addr_reg + 1'b1;
            transfer_count <= transfer_count + 1'b1;
            state <= READ;
          end
        end

        DONE: begin
          DMA_BUSY <= 0;
          DMA_DONE <= 1;
          state <= IDLE;
        end 

        default: begin
          state <= IDLE;
          DMA_BUSY <= 0;
        end
      endcase
    end
  end

  //RAM CONTROL LOGIC
  always @(*) begin
    //disable both blocks by default case
    CS_0 = 1;
    CS_1 = 1;
    OE_0 = 0;
    OE_1 = 1;
    WS_0 = 0;
    WS_1 = 0;
    addr_0 = 0;
    addr_1 = 0;

    //based on direction pick which block is source or destination
    if (direction_reg == 0) begin
      addr_0 = src_addr_reg;
      addr_1 = dest_addr_reg;
    end

    else begin
      addr_0 = dest_addr_reg;
      addr_1 = src_addr_reg;
    end

    case (state)
      //READ FROM SOURCE
      READ, CAPTURE: begin
        if (direction_reg == 0) begin
          CS_0 = 0;
          OE_0 = 1;
        end
        else begin
          CS_1 = 0;
          OE_1 = 1;
        end
      end
      //WRITE TO DESTINATION
      WRITE_SETUP, WRITE_STROBE: begin
        if (direction_reg == 0) begin
          CS_1 = 0;
          OE_1 = 0;
          if (state == WRITE_STROBE) 
            WS_1 = 1;
        end
        else begin
          CS_0 = 0;
          OE_0 = 0;
          if (state == WRITE_STROBE)
            WS_0 = 1;
        end
      end
    endcase
  end
endmodule
  
