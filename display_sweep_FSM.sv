/*This module is the line that sweeps across the VGA screen.
It uses the ticks from each period of the swervo so that they are in synch when looking 
at on hardware.
*/
module display_sweep_FSM #(
	parameter bit MIRROR   = 1'b0,   // 1 = flip left/right if the sweep runs backward
	parameter int LAST_IDX = 200     // highest servo index
) (
	input  logic clk, reset,
	input  logic ready,        // radar finished drawing (from init_fsm)
	input  logic tick,         // servo period_done, one-cycle pulse
	input  logic [7:0] idx,    // servo position, 0 to LAST_IDX
	input  logic line_done,    // done flag from line_drawer
	output logic line_reset,   // one-cycle pulse that loads a line into line_drawer
	output logic drawing,      // write enable for the sweep layer
	output logic color,        // 1 = drawing the new line, 0 = erasing the old one
	output logic busy,         // high while a tick is being processed
	output logic [10:0] x0, y0, x1, y1
);

	typedef enum logic [1:0] {S_IDLE, S_LOAD, S_RUN} state_t;
	state_t ps = S_IDLE, ns;

	logic [7:0] cur_idx, prev_idx;   // line being drawn / line drawn last tick
	logic       erase;               // 1 while erasing the old line

	// servo index to ROM address, optionally mirrored
	logic [7:0] new_pos;
	assign new_pos = MIRROR ? (8'(LAST_IDX) - idx) : idx;

	// which ROM entry to use right now
	logic [7:0] sel;
	assign sel = erase ? prev_idx : cur_idx;

	sweep_rom rom (.idx(sel), .x0, .y0, .x1, .y1);

	// next-state logic
	always_comb begin
		ns = ps;
		case (ps)
			S_IDLE: if (ready & tick) ns = S_LOAD;
			S_LOAD: ns = S_RUN;                                  // one cycle: load pulse
			S_RUN:  if (line_done) ns = erase ? S_LOAD : S_IDLE; // erase done -> draw, draw done -> idle
			default: ns = S_IDLE;
		endcase
	end

	// state and index registers
	always_ff @(posedge clk) begin
		if (reset) begin
			ps       <= S_IDLE;
			erase    <= 1'b1;
			cur_idx  <= 8'd100;   // straight up, same as the servo's start
			prev_idx <= 8'd100;
		end else begin
			ps <= ns;
			case (ps)
				S_IDLE: if (ready & tick) begin
					cur_idx <= new_pos;
					erase   <= 1'b1;
				end
				S_RUN: if (line_done) begin
					if (erase) erase    <= 1'b0;      // old line gone, now draw the new one
					else       prev_idx <= cur_idx;   // new line drawn, remember it
				end
				default: ;
			endcase
		end
	end

	assign line_reset = (ps == S_LOAD);
	assign drawing    = (ps == S_RUN);
	assign color      = ~erase;
	assign busy       = (ps != S_IDLE);

endmodule  // sweep_FSM
