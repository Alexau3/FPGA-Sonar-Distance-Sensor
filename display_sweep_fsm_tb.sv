// This is the testbench for our display_sweep_fsm module
// tracking the sweep up and down of a few indexes and monitoring
// the output values, tracking the reset behavior.

`timescale 1 ns / 1 ps
module display_sweep_fsm_tb();
	logic clk, reset, ready, tick, line_done;
	logic [7:0] idx;
	logic line_reset, drawing, color, busy;
	logic [10:0] x0, y0, x1, y1;

	display_sweep_FSM dut (.clk, .reset, .ready, .tick, .idx, .line_done,
	                       .line_reset, .drawing, .color, .busy, .x0, .y0, .x1, .y1);

	parameter CLOCK_PERIOD = 100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD/2) clk <= ~clk;
	end

	// servo positions to sweep through: up four steps, then back down four steps
	// N equals the number of entries in the list
	localparam int N = 8;
	logic [7:0] seq [0:N-1] = '{8'd101, 8'd102, 8'd103, 8'd104,
	                            8'd103, 8'd102, 8'd101, 8'd100};

	int errors = 0;
	
	initial begin
		{ reset, ready, tick, line_done } <= 4'b1100; 
		{ idx } <= 8'd100;  @(posedge clk); #1;
							 @(posedge clk); #1;
		{ reset } <= 0; @(posedge clk); #1;

		for (int i = 0; i < N; i++) begin
			idx = seq[i];
			tick = 1;
			@(posedge clk); #1;
			tick = 0;

			// LOAD, then RUN: loads the prev line to erase, color is off/0
			if (line_reset !== 1 || color !== 0) begin
				errors++;
				$display("FAIL idx %0d: erase LOAD", seq[i]);
			end
			
			@(posedge clk); #1;
			
			// Run, waits for the line to finish drawing
			// color should be 0, but drawing is active
			if (drawing !== 1 || color !== 0) begin
				errors++;
				$display("FAIL idx %0d: erase RUN", seq[i]);
			end
			
			// simulates finished drawing
			line_done = 1;
			@(posedge clk); #1;
			line_done = 0;

			// LOAD, then RUN again: drawing the new line, so color is 1
			if (line_reset !== 1 || color !== 1) begin
				errors++;
				$display("FAIL idx %0d: draw LOAD", seq[i]);
			end
			@(posedge clk); #1;
			
			// Run, waits for the line to finish drawing
			// color should be 1, and drawing is active
			if (drawing !== 1 || color !== 1) begin
				errors++;
				$display("FAIL idx %0d: draw RUN", seq[i]);
			end
			
			// simulates finished drawing
			line_done = 1;
			@(posedge clk); #1;
			line_done = 0;

			// idle again, and prev_idx holds the line just drawn
			if (busy !== 0) begin  // no longer busy
				errors++;
				$display("FAIL idx %0d: not idle", seq[i]);
			end
			
			// checks if the finished line is recorded to prev index
			if (dut.prev_idx !== seq[i]) begin
				errors++;
				$display("FAIL idx %0d: prev_idx = %0d", seq[i], dut.prev_idx);
			end
		end

		if (errors == 0)
			$display("PASS: display_sweep_FSM, all checks passed");
		else
			$display("FAIL: display_sweep_FSM, %0d errors", errors);
		
		$stop;
	end
	
endmodule  // display_sweep_fsm_tb
