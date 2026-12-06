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

	logic reset;                      // video driver reset, kept at 0
	logic [9:0] x;
	logic [8:0] y;
	logic [7:0] r, g, b;
	
	video_driver #(.WIDTH(640), .HEIGHT(480))
		v1 (.CLOCK_50, .reset, .x, .y, .r, .g, .b,
			 .VGA_R, .VGA_G, .VGA_B, .VGA_BLANK_N,
			 .VGA_CLK, .VGA_HS, .VGA_SYNC_N, .VGA_VS);
	
	// signals 
	logic [10:0] dx0, dy0, dx1, dy1;   // radar drawer endpoints
	logic [10:0] sx0, sy0, sx1, sy1;   // sweep endpoints
	logic [10:0] lx0, ly0, lx1, ly1;   // line_drawer endpoints
	logic [10:0] l_x, l_y;             // line_drawer pixel output
	logic [10:0] c_x, c_y;             // clear_screen pixel
	logic [10:0] fb_x, fb_y;           // shared write address
	logic pix_radar, pix_sweep;        // read data from each layer
	logic radar_we, sweep_we;          // write enable for each layer
	logic drawing, clearing, clear_done;
	logic pulse, done, radar_done;
	logic clear_start, radar_start, ready;
	logic ld_reset, draw_reset;
	logic sw_line_reset, sw_drawing, sw_color, sw_busy;
	logic period_done;
	logic [7:0] servo_idx;
	
	// reset (SW[9])
	logic r_raw, system_reset;
	assign r_raw = SW[9];
	synch synch_s (.clock(CLOCK_50), .reset(reset), .in(r_raw), .out(system_reset));
	
	// startup: clear, then draw the radar once
	init_fsm startup (.clk(CLOCK_50),
							.reset(system_reset),
							.clear_done,
							.radar_done,
							.clear_start,
							.radar_start,
							.ready);
	
	// shared write path
	assign fb_x = clearing ? c_x : l_x;
	assign fb_y = clearing ? c_y : l_y;
	
	// radar screen and sweep separated to its own layers
	// each layer has its own write enable; the clear sweep writes 0 to both
	assign radar_we = clearing | drawing;
	assign sweep_we = clearing | sw_drawing;
	
	// ready switches whose line coords the line_drawer takes from
	// the radar init or the sweeper
	assign lx0 = ready ? sx0 : dx0;
	assign ly0 = ready ? sy0 : dy0;
	assign lx1 = ready ? sx1 : dx1;
	assign ly1 = ready ? sy1 : dy1;
	assign ld_reset = ready ? sw_line_reset : (draw_reset | clearing);
	
	line_drawer lines (.clk(CLOCK_50),
							 .reset(ld_reset),
							 .x0(lx0), .y0(ly0), .x1(lx1), .y1(ly1),
							 .x(l_x), .y(l_y),
							 .done);
	
	// the two layers: radar and sweeper
	fb_ram fb_radar (.clk(CLOCK_50),
						  .write_enable(radar_we),
						  .wdata(~clearing),
						  .wx(fb_x), .wy(fb_y),
						  .rx(x), .ry(y),
						  .rdata(pix_radar));
	
	fb_ram fb_sweep (.clk(CLOCK_50),
						  .write_enable(sweep_we),
						  .wdata(~clearing & sw_color),   // 0 while clearing or erasing
						  .wx(fb_x), .wy(fb_y),
						  .rx(x), .ry(y),
						  .rdata(pix_sweep));
	
	// ---------------- radar drawing (runs once at startup) ----------------
	draw_speed speed (.clk(CLOCK_50),
							.reset(system_reset),
							.clk_sel(SW[6:5]),
							.pulse(pulse));
	
	drawer #(.ID_BITS(7), .LAST(65)) radar
					(.clk(CLOCK_50),
					 .start(radar_start),
					 .reset(system_reset),
					 .line_done(done),
					 .step(pulse),
					 .line_reset(draw_reset),
					 .drawing(drawing),
					 .done(radar_done),
					 .x0(dx0), .y0(dy0), .x1(dx1), .y1(dy1));
	
	screen_counter clear (.start(clear_start),
								 .clk(CLOCK_50),
								 .reset(system_reset),
								 .x(c_x), .y(c_y),
								 .active(clearing),
								 .done(clear_done));
	
	// ---------------- servo position and the on-screen sweep ----------------
	// TEMPORARY tick: one pulse every 20 ms (1,000,000 clocks). Replace with the
	// real PWM module's period_done when the servo is connected.
	logic [20:0] tick_cnt;
	always_ff @(posedge CLOCK_50) begin
		if (system_reset) begin
			tick_cnt    <= '0;
			period_done <= 1'b0;
		end else if (tick_cnt == 21'd1_999_999) begin
			tick_cnt    <= '0;
			period_done <= 1'b1;
		end else begin
			tick_cnt    <= tick_cnt + 1'b1;
			period_done <= 1'b0;
		end
	end
	
	servo_sweep_FSM servo (.clk(CLOCK_50),
								  .reset(system_reset),
								  .period_done,
								  .pulse_length(),
								  .idx(servo_idx),
								  .moving_right());
	
	display_sweep_FSM sweeper (.clk(CLOCK_50),
							 .reset(system_reset),
							 .ready,
							 .tick(period_done),
							 .idx(servo_idx),
							 .line_done(done),
							 .line_reset(sw_line_reset),
							 .drawing(sw_drawing),
							 .color(sw_color),
							 .busy(sw_busy),
							 .x0(sx0), .y0(sy0), .x1(sx1), .y1(sy1));
	
	// ---------------- color: sweep on top of radar ----------------
	always_comb begin
		if (pix_sweep)      {r, g, b} = 24'h8CFF8C;   // bright green
		else if (pix_radar) {r, g, b} = 24'h006E00;   // dim green
		else                {r, g, b} = 24'h000000;
	end
	
	// debug: LEDR[9] = ready, LEDR[7:2] = servo index bits, LEDR[1] = radar drawing, LEDR[0] = clearing
	assign LEDR = {ready, 1'b0, servo_idx[7:2], drawing, clearing};
	
	assign HEX0 = '1;
	assign HEX1 = '1;
	assign HEX2 = '1;
	assign HEX3 = '1;
	assign HEX4 = '1;
	assign HEX5 = '1;
	assign reset = 0;
	
endmodule  // DE1_SoC
