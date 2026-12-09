/*This module controls the angle at which the servo moves to. It produces a pulse length 
which is sent to the servo driver and turns that into the pwm signal.
Inpputs: clk reset
		period_done - Indicator to change states
outputs pulse_length - currenty pulse width in clock ticks
*/
module servo_sweep_FSM #(
	parameter int CLK_HZ     = 50_000_000,
	parameter int MIN_PULSE  = 50_000,     // 1 ms
	parameter int MAX_PULSE  = 100_000,    // 2 ms
	parameter int PWM_HZ    = 50,       // servo frame rate (20 ms period)
	parameter int SWEEP_MS  = 4000,     // time for one side-to-side sweep
	parameter int FRAMES_PER_SWEEP = SWEEP_MS * PWM_HZ / 1000,
	parameter int STEP      = (MAX_PULSE - MIN_PULSE) / FRAMES_PER_SWEEP
) (
	input logic clk, reset, period_done,
	output [19:0] pulse_length
);
	enum logic [1:0] {S_IDLE, S_LEFT, S_RIGHT} ps, ns;
	
	logic [19:0] counter, next_count;
	
	always_ff @(posedge clk) begin // state logic
		if(reset) begin
			ps <= S_IDLE;
			counter <= 20'((MIN_PULSE + MAX_PULSE) / 2);  // 75000, centered
		end else if (period_done) begin
			ps <= ns;
			counter <= next_count;
		end
	end
	
	always_comb begin
		ns = ps;
		next_count = counter;
		case (ps)
			S_IDLE: ns = S_LEFT; // Idle state starts moving left
			
			S_LEFT: begin // pulse shrinks and servo moves towards 0 degrees
				if (counter <= MIN_PULSE + STEP) begin
					ns = S_RIGHT;
					next_count = 20'(MIN_PULSE);
				end else
					next_count = counter - 20'(STEP);
			end
			
			S_RIGHT: begin // pulse increases until reached max value
				if (counter >= MAX_PULSE - STEP) begin
					ns = S_LEFT;
					next_count = 20'(MAX_PULSE);
				end else
					next_count = counter + 20'(STEP);
			end
			
			default: ns = S_IDLE;
			
		endcase
	end
	
	assign pulse_length = counter;

endmodule  // servo_sweep_FSM
