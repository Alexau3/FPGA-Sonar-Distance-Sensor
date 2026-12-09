/*This module controls the speed at which the servo moves left and right.
The idea is that we generate a pwm signal holding the duty cycle from 0.5ms - 2.5 ms so that the servo 
sweeps. 
inputs: clk reset
		pulse_tick - the number of clock cycles it takes to keep the pwm high for 20ms
output: PWM_signal - The signal sent to the servo to move it
		frame_end - status indicator that signals the end of a 20ms period

*/
module servo_driver #(
	parameter logic [19:0] PERIOD    = 20'd1_000_000, // length of a period
	parameter logic [19:0] MIN_TICKS = 20'd50_000, //0.5 ms
	parameter logic [19:0] MAX_TICKS = 20'd100_000, // 1ms
	parameter logic [19:0] CENTER    = 20'd75_000 // 0.75ms
)(
	input logic clk, reset,
	input logic [19:0] pulse_tick,
	output logic PWM_signal, frame_end
);

	logic [19:0] counter;
	logic [19:0] width_reg;
	logic [19:0] clamped;

	assign frame_end = (counter == PERIOD - 1);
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
