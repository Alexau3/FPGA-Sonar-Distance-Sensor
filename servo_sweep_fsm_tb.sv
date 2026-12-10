// this is the testbench for the servo sweeper fsm that outputs
// a pulse between 1 - 2 ms that determines the angle of the servo
// from 0 to 180. Test include:
// - max and min pulse widths are reached
// - reset behavior
// - continuous sweep right and left
// - output pulse length is within legal range

`timescale 1 ns / 1 ps

module servo_sweep_fsm_tb();
	logic clk, reset, period_done;
	logic [19:0] pulse_length;  // should be within 1 (50_000 cycles) - 2 (100_000 cycles) ms
	
	servo_sweep_FSM dut(.clk, .reset, .period_done, .pulse_length);
	
	parameter CLOCK_PERIOD=100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD/2) clk <= ~clk;
	end
	
	// self-checks
	localparam int MIN_P = 50_000, MAX_P = 100_000, STEP = 250, CENTER = 75_000;
	
	int errors = 0;
	int seen_min = 1_000_000, seen_max = 0;
	
	always @(posedge clk) begin
		// never leave the servo's legal range
		if (!reset && (pulse_length < MIN_P || pulse_length > MAX_P)) begin
			errors++;
			$display("FAIL t=%0t: pulse_length %0d out of range", $time, pulse_length);
		end
		
		// should eventually reach the min / max pulse length (in cycles)
		if (!reset) begin
			if (pulse_length < seen_min) seen_min = pulse_length;
			if (pulse_length > seen_max) seen_max = pulse_length;
		end
	end
	
	// start simulation
	initial begin
		{ reset, period_done } <= 2'b10; @(posedge clk);
													@(posedge clk);
		#1 if (pulse_length !== CENTER) begin
			errors++;
			$display("FAIL: after reset pulse_length = %0d, expected %0d", pulse_length, CENTER);
		end
		
		// period_done held high: one step per clock, so 405 clocks covers both ends
		{ reset, period_done } <= 2'b00; @(posedge clk);
				 { period_done } <= 1'b1;  @(posedge clk);
									repeat(405) @(posedge clk);
		
		// reset together with period_done: reset must win
		{ reset, period_done } <= 2'b11; @(posedge clk);
		{ reset, period_done } <= 2'b10; @(posedge clk);
													@(posedge clk);
		#1 if (pulse_length !== CENTER) begin
			errors++;
			$display("FAIL: reset did not win over period_done, pulse_length = %0d", pulse_length);
		end
		
		{ reset, period_done } <= 2'b00; @(posedge clk);
									repeat(5) 	@(posedge clk);
		
		if (seen_min !== MIN_P) begin 
			errors++;
			$display("FAIL: never reached %0d (min seen %0d)", MIN_P, seen_min);
		end
		
		if (seen_max !== MAX_P) begin
			errors++;
			$display("FAIL: never reached %0d (max seen %0d)", MAX_P, seen_max);
		end

		if (errors == 0) $display("PASS: servo_sweep_FSM, all checks passed");
		else             $display("FAIL: servo_sweep_FSM, %0d errors", errors);
		$stop;
	end
endmodule  // servo_sweep_fsm_tb