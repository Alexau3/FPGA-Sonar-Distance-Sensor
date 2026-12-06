module servo_driver #(
	parameter logic [19:0] PERIOD    = 20'd1_000_000,
	parameter logic [19:0] MIN_TICKS = 20'd50_000,
	parameter logic [19:0] MAX_TICKS = 20'd100_000,
	parameter logic [19:0] CENTER    = 20'd75_000
)(
	input logic clk, reset,
	input logic [19:0] pulse_tick,
	output logic PWM_signal, frame_done
);

	logic [19:0] counter;
	logic [19:0] width_reg;
	logic [19:0] clamped;
	logic frame_end;

	assign frame_end = (counter == PERIOD - 1);
	assign frame_done = frame_end;
	// Frame counter for for 50Hz freq PWM
	always_ff @(posedge clk) begin
		if (reset)
			counter <= 20'd0;
		else if (frame_end)
			counter <= 20'd0;
		else
			counter <= counter + 20'd1;
	end

	// clamp to set bounds of servo
	always_comb begin
		if (pulse_tick < MIN_TICKS)      clamped = MIN_TICKS;
		else if (pulse_tick > MAX_TICKS) clamped = MAX_TICKS;
		else                             clamped = pulse_tick;
	end

	// The latch: loads once per frame, holds otherwise
	always_ff @(posedge clk) begin
		if (reset)          width_reg <= CENTER;
		else if (frame_end) width_reg <= clamped;
	end

	// registered the output PWM signal
	always_ff @(posedge clk) begin
		if (reset)
			PWM_signal <= 1'b0;
		else if (counter < width_reg)
			PWM_signal <= 1'b1;
		else
  			PWM_signal <= 1'b0;
   end

endmodule  // servo_driver