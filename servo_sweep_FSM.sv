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
	output logic [19:0] pulse_length,
	output logic [7:0] idx,
	output logic moving_right
);
	localparam int IDX_MAX = (MAX_PULSE - MIN_PULSE) / STEP;                       // 200
	localparam int IDX_MID = (((MIN_PULSE + MAX_PULSE) / 2) - MIN_PULSE) / STEP;   // 100
	
	enum logic [1:0] {S_IDLE, S_LEFT, S_RIGHT} ps, ns;
	
	logic [19:0] counter, next_count;
	logic [7:0]  next_idx;
	
	always_ff @(posedge clk) begin
		if(reset) begin
			ps <= S_IDLE;
			counter <= 20'((MIN_PULSE + MAX_PULSE) / 2);  // 75000, centered
			idx <= 8'(IDX_MID);
		end else if (period_done) begin
			ps <= ns;
			counter <= next_count;
			idx <= next_idx;
		end
	end
	
	always_comb begin
		ns = ps;
		next_count = counter;
		next_idx = idx;
		case (ps)
			S_IDLE: ns = S_LEFT;
			
			S_LEFT: begin
				if (counter <= MIN_PULSE + STEP) begin
					ns = S_RIGHT;
					next_count = 20'(MIN_PULSE);
					next_idx = 8'd0;
				end else
					next_count = counter - 20'(STEP);
					next_idx = idx - 8'd1;
			end
			
			S_RIGHT: begin
				if (counter >= MAX_PULSE - STEP) begin
					ns = S_LEFT;
					next_count = 20'(MAX_PULSE);
					next_idx = 8'(IDX_MAX);
				end else
					next_count = counter + 20'(STEP);
					next_idx = idx + 8'd1;
			end
			
			default: ns = S_IDLE;
			
		endcase
	end
	
	assign pulse_length = counter;
	assign moving_right = (ps == S_RIGHT);

endmodule  // servo_sweep_FSM
