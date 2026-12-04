module DE1_SoC (HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, KEY, LEDR, SW,
					 CLOCK_50, VGA_R, VGA_G, VGA_B, VGA_BLANK_N, VGA_CLK, VGA_HS, VGA_SYNC_N, VGA_VS);
	output logic [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
	output logic [9:0] LEDR;
	input logic [3:0] KEY;
	input logic [9:0] SW;

	input CLOCK_50;
	output [7:0] VGA_R;
	output [7:0] VGA_G;
	output [7:0] VGA_B;
	output VGA_BLANK_N;
	output VGA_CLK;
	output VGA_HS;
	output VGA_SYNC_N;
	output VGA_VS;

	logic reset;
	logic [9:0] x;
	logic [8:0] y;
	logic [7:0] r, g, b;
	
	video_driver #(.WIDTH(640), .HEIGHT(480))
		v1 (.CLOCK_50, .reset, .x, .y, .r, .g, .b,
			 .VGA_R, .VGA_G, .VGA_B, .VGA_BLANK_N,
			 .VGA_CLK, .VGA_HS, .VGA_SYNC_N, .VGA_VS);
			 
	logic [10:0] dx0, dy0, dx1, dy1; // drawer inputs
	logic [10:0] l_x, l_y;	 // line_drawer output
	logic [10:0] c_x, c_y; 	 // clear inputs
	logic [10:0] fb_x, fb_y; // framebuffer input
	logic pix, write_enable;
	logic clearing, clear_done; // status
	logic pulse, done;
	logic pixel_color;
	
	logic ld_reset, draw_reset;
	
	assign write_enable = clearing | SW[8];
	assign pixel_color = clearing ? 1'b0 : 1'b1;
	
	assign fb_x = clearing ? c_x : l_x;
	assign fb_y = clearing ? c_y : l_y;
	assign ld_reset = draw_reset | clearing;
	
	
	fb_ram fb (.clk(CLOCK_50),
				 .write_enable,
				 .wdata(pixel_color),
				 .wx(fb_x), .wy(fb_y),
				 .rx(x), .ry(y),
				 .rdata(pix)
				 );
				 
	draw_speed speed (.clk(CLOCK_50),
						   .reset(SW[9]),
							.clk_sel(SW[6:5]),
							.pulse(pulse)
							);
	
	line_drawer lines (.clk(CLOCK_50),
							 .reset(ld_reset),
							 .x0(dx0),
							 .y0(dy0),
							 .x1(dx1),
							 .y1(dy1),
							 .x(l_x),
							 .y(l_y),
							 .done);
	
	drawer radar (.clk(CLOCK_50), 
					 .start(SW[8]), 
					 .reset(SW[9]),
					 .line_done(done),
					 .step(pulse),
					 .line_reset(draw_reset),
					 .x0(dx0),
					 .y0(dy0),
					 .x1(dx1),
					 .y1(dy1)
					 );
	
	screen_counter clear(.start(SW[9]),
						 .clk(CLOCK_50),
						 .reset(1'b0),
						 .x(c_x),
						 .y(c_y),
						 .active(clearing),
						 .done(clear_done)
						);
	
	
	//	always_ff @(posedge CLOCK_50) begin
	//		r <= SW[7:0];
	//		g <= x[7:0];
	//		b <= y[7:0];
	//	end
	
	assign {r, g, b} = pix ? 24'h00FF00 : 24'h000000;
	
	assign HEX0 = '1;
	assign HEX1 = '1;
	assign HEX2 = '1;
	assign HEX3 = '1;
	assign HEX4 = '1;
	assign HEX5 = '1;
	assign reset = 0;
	
endmodule  // DE1_SoC


`timescale 1 ps / 1 ps
module DE1_SoC_testbench ();
	logic [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
	logic [9:0] LEDR, SW;
	logic [3:0] KEY;
	logic CLOCK_50;
	logic [7:0] VGA_R, VGA_G, VGA_B;
	logic VGA_BLANK_N, VGA_CLK, VGA_HS, VGA_SYNC_N, VGA_VS;
	
	// instantiate module
	DE1_SoC dut (.*);
	
	// create simulated clock
	parameter T = 20;
	initial begin
		CLOCK_50 <= 0;
		forever #(T/2) CLOCK_50 <= ~CLOCK_50;
	end  // clock initial
	
	// simulated inputs
	initial begin
		
		$stop();
	end  // inputs initial
	
endmodule  // DE1_SoC_testbench