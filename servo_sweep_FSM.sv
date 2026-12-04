module servo_sweep_FSM (
	input logic clk, reset,
	output [19:0] pulse_tick
);
	enum logic [1:0] {S_IDLE, S_LEFT, S_RIGHT} ps, ns;
	
	logic [19:0] counter;
	always_ff @(posedge clk) begin
		if(reset) begin
			ps <= S_IDLE;
			counter <= 75000;
		end else begin
			ps <= ns;
			counter <= next_count;
		end
	end
	
	always_comb begin
		ns = ps;
		next_count = counter;
		case (ps)
			S_IDLE: ns = S_LEFT;
			
			S_LEFT: begin
				if (counter <= 50000) begin
					ns = S_RIGHT;
					next_count = counter + 20'd1;
				end else
					next_count = counter - 20'd1;
			end
			
			S_RIGHT: begin
				if (counter >= 100000) begin
					ns = S_LEFT;
					next_count = counter - 20'd1;
				end else
					next_count = counter + 20'd1;
			end
		endcase
	end

endmodule  // servo_sweep_FSM