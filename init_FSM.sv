// Init_FSM: an FSM that helps with building the radar
// screen from reset, clearing first the drawing the radar
// outputs a clear_start and radar start as an enable
// for screen counter to clear and drawer to start drawing
// and reads the done signal of from those to module. Output
// and holds ready while the screen is ready to go

module init_fsm(
	input logic clk, reset, 
	input logic clear_done, radar_done,
	output logic clear_start, radar_start, ready
);
	
	// start ps at S_START on boot
	enum logic [1:0] {S_START, S_CLEAR, S_DRAW, S_READY} ps = S_START, ns;
	
	// sequential logic
	always_ff @(posedge clk) begin
		if (reset)
			ps <= S_START;
		else
			ps <= ns;
	end
	
	// combinational logic, using input done signals
	// to move on to the next stage
	always_comb begin
		ns = ps;
		case (ps)
			S_START: ns = S_CLEAR;
			S_CLEAR: if (clear_done) ns = S_DRAW;
			S_DRAW:  if (radar_done) ns = S_READY;
			S_READY: ns = S_READY;
		endcase
	end
	
	// assigns pulse to start clearing and drawing
	assign clear_start = (ps == S_START);
	assign radar_start = (ps == S_CLEAR) & clear_done;
	
	// signal that the radar is ready
	assign ready = (ps == S_READY);

endmodule  // init_fsm