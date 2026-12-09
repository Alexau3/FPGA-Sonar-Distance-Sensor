module DE1_SoC (HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, KEY, LEDR, SW,
					 CLOCK_50, VGA_R, VGA_G, VGA_B, VGA_BLANK_N, VGA_CLK, VGA_HS, VGA_SYNC_N, VGA_VS, GPIO_0);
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
	inout  wire [33:29] GPIO_0;    // servo, sensor trig, sensor echo

	localparam int SERVO_PIN = 33;
	localparam int TRIG_PIN  = 31;
	localparam int ECHO_PIN  = 29;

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
	fb_ram fb_radar (.wclk(CLOCK_50), .rclk(CLOCK_50),
						  .write_enable(radar_we),
						  .wdata(~clearing),
						  .wx(fb_x), .wy(fb_y),
						  .rx(x), .ry(y),
						  .rdata(pix_radar));
	
	fb_ram fb_sweep (.wclk(CLOCK_50), .rclk(CLOCK_50),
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
	// the real servo + sensor controller. tick = one pulse per 20 ms servo frame, servo_idx = sweep line 0..200
	logic stop, echo, pwm, trig, sample_valid, sweep_end, dir_up;
	logic [6:0] angle_idx;
	logic [8:0] distance;
	assign stop = SW[0];
	assign echo = GPIO_0[ECHO_PIN];

	sweep_controller ctrl (.clk(CLOCK_50), .reset(system_reset), .stop, .echo,
								  .pwm, .trig, .angle_idx, .distance, .sample_valid, .sweep_end, .dir_up,
								  .disp_idx(servo_idx), .tick(period_done));

	// GPIO: drive servo + trig, everything else (including echo) stays an input
	genvar gp;
	generate
		for (gp = 29; gp <= 33; gp++) begin : gpio
			if      (gp == SERVO_PIN) assign GPIO_0[gp] = pwm;
			else if (gp == TRIG_PIN)  assign GPIO_0[gp] = trig;
			else                      assign GPIO_0[gp] = 1'bz;
		end
	endgenerate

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
	
	// ---------------- detected objects: red = within threshold, green = farther ----------------
	// threshold = (SW[4:1] + 1) * 10 cm  (10 .. 160 cm).  Dots are drawn when a sample is saved.
	logic [7:0] thr_cm;
	assign thr_cm = 8'((SW[4:1] + 5'd1) * 8'd10);

	logic [10:0] ox, oy;
	logic obj_g_we, obj_r_we, obj_wdata, obj_busy;
	logic pix_obj_g, pix_obj_r;

	object_plotter plotter (.clk(CLOCK_50), .reset(system_reset), .ready,
									.sample_valid, .angle_idx, .distance, .thr_cm,
									.wx(ox), .wy(oy), .we_green(obj_g_we), .we_red(obj_r_we), .wdata(obj_wdata),
									.busy(obj_busy));

	// the screen clear also wipes the object layers
	fb_ram fb_obj_g (.wclk(CLOCK_50), .rclk(CLOCK_50),
						  .write_enable(clearing | obj_g_we),
						  .wdata(clearing ? 1'b0 : obj_wdata),
						  .wx(clearing ? c_x : ox), .wy(clearing ? c_y : oy),
						  .rx(x), .ry(y), .rdata(pix_obj_g));
	fb_ram fb_obj_r (.wclk(CLOCK_50), .rclk(CLOCK_50),
						  .write_enable(clearing | obj_r_we),
						  .wdata(clearing ? 1'b0 : obj_wdata),
						  .wx(clearing ? c_x : ox), .wy(clearing ? c_y : oy),
						  .rx(x), .ry(y), .rdata(pix_obj_r));

	// ---------------- color: red dots, green dots, sweep line, radar ----------------
	always_comb begin
		if      (pix_obj_r)  {r, g, b} = 24'hFF2020;   // object within the threshold
		else if (pix_obj_g)  {r, g, b} = 24'h00FF00;   // object farther away
		else if (pix_sweep)  {r, g, b} = 24'h8CFF8C;   // bright green sweep line
		else if (pix_radar)  {r, g, b} = 24'h006E00;   // dim green radar
		else                 {r, g, b} = 24'h000000;
	end

	// HEX5..3 = threshold (cm), HEX2..0 = latest distance
	radar_status stat (.clk(CLOCK_50), .reset(system_reset), .sample_valid, .distance, .thr_cm,
							 .HEX0, .HEX1, .HEX2, .HEX3, .HEX4, .HEX5);

	// LEDR: 9 ready, 7 plotter busy, 6 stop, 5 sweeping up, 4 toggles per sample, 3 echo pin, 2 servo PWM, 1 radar drawing, 0 clearing
	logic sample_led;
	always_ff @(posedge CLOCK_50) begin
		if (system_reset) sample_led <= 1'b0;
		else if (sample_valid) sample_led <= ~sample_led;
	end
	assign LEDR = {ready, 1'b0, obj_busy, stop, dir_up, sample_led, echo, pwm, drawing, clearing};

	assign reset = 0;

endmodule  // DE1_SoC
