// this is a testbench for the init fsm module, which
// acts as a starting point after a reset that clears the screen
// and redraws the radar in its original state. This tb checks:
// - if ckear/radar start signals are high for one pulse
// - if radar_start follows after radar done
// - checks each state properly transitions to the next
// - checks that ready comes up when clear and draw radar finishes
// - reset behavior

`timescale 1 ns / 1 ps

module init_fsm_tb();
	logic clk, reset, clear_done, radar_done;
	logic clear_start, radar_start, ready;

	init_FSM dut (.clk, .reset, .clear_done, .radar_done, .clear_start, .radar_start, .ready);

	parameter CLOCK_PERIOD = 100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD/2) clk <= ~clk;
	end
	
	int errors = 0;
	
	initial begin
		reset = 0; clear_done = 0; radar_done = 0;
		#1;

		// starts in S_START: clear_start is high
		if (clear_start !== 1) begin 
			errors++; 
			$display("FAIL: clear_start should be high at start");
		end
		
		// one clock later: in S_CLEAR, clear_start is gone
		@(posedge clk); #1;
		if (clear_start !== 0) begin
			errors++; 
			$display("FAIL: clear_start should last one cycle");
		end
		
		if (ready !== 0) begin
			errors++; 
			$display("FAIL: ready too early (S_CLEAR)");
		end
		
		// clear_done makes radar_start go high
		clear_done = 1; #1;
		if (radar_start !== 1) begin
			errors++;
			$display("FAIL: radar_start should follow clear_done");
		end
		
		@(posedge clk); #1;
		clear_done = 0;

		// now in S_DRAW: not ready until radar_done
		repeat (3) begin @(posedge clk); #1; end
		
		if (ready !== 0) begin
			errors++;
			$display("FAIL: ready too early (S_DRAW)");
		end
		
		radar_done = 1;		// radar done pulse comes from drawer
		@(posedge clk); #1;
		radar_done = 0;
		
		if (ready !== 1) begin
			errors++;
			$display("FAIL: ready should be high after radar_done");
		end
		
		// stays ready
		repeat (3) begin @(posedge clk); #1; end
		if (ready !== 1) begin errors++; $display("FAIL: ready should stay high"); end

		// reset goes back to the start
		reset = 1;
		repeat (2) begin @(posedge clk); #1; end
		reset = 0;
		if (ready !== 0) begin
			errors++;
			$display("FAIL: ready should drop on reset");
		end
		
		if (clear_start !== 1) begin
			errors++;
			$display("FAIL: clear_start should be high after reset");
		end

		if (errors == 0) 
			$display("PASS: init_fsm, all checks passed");
		else
			$display("FAIL: init_fsm, %0d errors", errors);
		
		$stop;
	end
endmodule  // init_fsm_tb