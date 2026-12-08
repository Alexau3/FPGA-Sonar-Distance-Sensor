/* Draws radar layout, feeding one line segment at a time, to a line_drawer.
 *
 * Inputs:
		reset		  - reset the state of the drawer to idle
 *   clk, start  - start is a one-cycle pulse 
 *   line_done   - done flag from line_drawer
 *		step		- waits for a pulse from draw_speed module
 * Outputs:
 *   x0,y0,x1,y1 - endpoints for the current segment
 *   line_reset  - pulse to load the segment into line_drawer
 */

module drawer#(parameter int ID_BITS = 7, parameter int LAST = 65)(
	input logic clk, reset, start, line_done, step,
	output logic line_reset, drawing, done,
	output logic [10:0] x0, y0, x1, y1
 );
 
 
	//conttrol logic
	logic clr_id; // restart id back to 0 
	logic incr_id; // ctrl incr id to draw next seg
	logic done_draw; // status when id reaches last segment
	
	// state logic
   typedef enum logic [1:0] {S_IDLE, S_LOAD, S_RUN} state_t;
	state_t ps = S_IDLE, ns;

	always_comb begin
		ns = ps;
		clr_id = 1'b0;
		incr_id = 1'b0;
		
		case(ps)
			S_IDLE: if(start) begin
							clr_id = 1'b1;
							ns = S_LOAD;
					  end
			S_LOAD: if (step) ns = S_RUN;        // wait here for the pulse
			S_RUN:  if(line_done) begin
							if(done_draw) begin
								ns = S_IDLE;
							end else begin
								incr_id = 1'b1;
								ns = S_LOAD;
							end
					  end
			default: ns = S_IDLE;
		endcase
	end // comb
	
	// State register
	always_ff @(posedge clk) begin
		if(reset) begin
			ps <= S_IDLE;
		end else begin
			ps <= ns;
		end
	end
	
	// external control output
	assign line_reset = (ps == S_LOAD) & step;
	
	// Datapath
	logic [ID_BITS-1:0] id = 0;
	
	always_ff @(posedge clk) begin
		if(clr_id) id <= 0;
		else if(incr_id) id <= id + 1;
	end
	
	assign done_draw = (id == LAST); // status
	assign drawing = (ps == S_RUN);
	assign done = (ps == S_RUN) & line_done & done_draw; // output done signal
	
	always_comb begin
		case(id)
			7'd0: begin x0 = 11'd380; y0 = 11'd420; x1 = 11'd378; y1 = 11'd404; end
			7'd1: begin x0 = 11'd378; y0 = 11'd404; x1 = 11'd372; y1 = 11'd390; end
			7'd2: begin x0 = 11'd372; y0 = 11'd390; x1 = 11'd362; y1 = 11'd378; end
			7'd3: begin x0 = 11'd362; y0 = 11'd378; x1 = 11'd350; y1 = 11'd368; end
			7'd4: begin x0 = 11'd350; y0 = 11'd368; x1 = 11'd336; y1 = 11'd362; end
			7'd5: begin x0 = 11'd336; y0 = 11'd362; x1 = 11'd320; y1 = 11'd360; end
			7'd6: begin x0 = 11'd320; y0 = 11'd360; x1 = 11'd304; y1 = 11'd362; end
			7'd7: begin x0 = 11'd304; y0 = 11'd362; x1 = 11'd290; y1 = 11'd368; end
			7'd8: begin x0 = 11'd290; y0 = 11'd368; x1 = 11'd278; y1 = 11'd378; end
			7'd9: begin x0 = 11'd278; y0 = 11'd378; x1 = 11'd268; y1 = 11'd390; end
			7'd10: begin x0 = 11'd268; y0 = 11'd390; x1 = 11'd262; y1 = 11'd404; end
			7'd11: begin x0 = 11'd262; y0 = 11'd404; x1 = 11'd260; y1 = 11'd420; end
			7'd12: begin x0 = 11'd440; y0 = 11'd420; x1 = 11'd436; y1 = 11'd389; end
			7'd13: begin x0 = 11'd436; y0 = 11'd389; x1 = 11'd424; y1 = 11'd360; end
			7'd14: begin x0 = 11'd424; y0 = 11'd360; x1 = 11'd405; y1 = 11'd335; end
			7'd15: begin x0 = 11'd405; y0 = 11'd335; x1 = 11'd380; y1 = 11'd316; end
			7'd16: begin x0 = 11'd380; y0 = 11'd316; x1 = 11'd351; y1 = 11'd304; end
			7'd17: begin x0 = 11'd351; y0 = 11'd304; x1 = 11'd320; y1 = 11'd300; end
			7'd18: begin x0 = 11'd320; y0 = 11'd300; x1 = 11'd289; y1 = 11'd304; end
			7'd19: begin x0 = 11'd289; y0 = 11'd304; x1 = 11'd260; y1 = 11'd316; end
			7'd20: begin x0 = 11'd260; y0 = 11'd316; x1 = 11'd235; y1 = 11'd335; end
			7'd21: begin x0 = 11'd235; y0 = 11'd335; x1 = 11'd216; y1 = 11'd360; end
			7'd22: begin x0 = 11'd216; y0 = 11'd360; x1 = 11'd204; y1 = 11'd389; end
			7'd23: begin x0 = 11'd204; y0 = 11'd389; x1 = 11'd200; y1 = 11'd420; end
			7'd24: begin x0 = 11'd500; y0 = 11'd420; x1 = 11'd494; y1 = 11'd373; end
			7'd25: begin x0 = 11'd494; y0 = 11'd373; x1 = 11'd476; y1 = 11'd330; end
			7'd26: begin x0 = 11'd476; y0 = 11'd330; x1 = 11'd447; y1 = 11'd293; end
			7'd27: begin x0 = 11'd447; y0 = 11'd293; x1 = 11'd410; y1 = 11'd264; end
			7'd28: begin x0 = 11'd410; y0 = 11'd264; x1 = 11'd367; y1 = 11'd246; end
			7'd29: begin x0 = 11'd367; y0 = 11'd246; x1 = 11'd320; y1 = 11'd240; end
			7'd30: begin x0 = 11'd320; y0 = 11'd240; x1 = 11'd273; y1 = 11'd246; end
			7'd31: begin x0 = 11'd273; y0 = 11'd246; x1 = 11'd230; y1 = 11'd264; end
			7'd32: begin x0 = 11'd230; y0 = 11'd264; x1 = 11'd193; y1 = 11'd293; end
			7'd33: begin x0 = 11'd193; y0 = 11'd293; x1 = 11'd164; y1 = 11'd330; end
			7'd34: begin x0 = 11'd164; y0 = 11'd330; x1 = 11'd146; y1 = 11'd373; end
			7'd35: begin x0 = 11'd146; y0 = 11'd373; x1 = 11'd140; y1 = 11'd420; end
			7'd36: begin x0 = 11'd560; y0 = 11'd420; x1 = 11'd552; y1 = 11'd358; end
			7'd37: begin x0 = 11'd552; y0 = 11'd358; x1 = 11'd528; y1 = 11'd300; end
			7'd38: begin x0 = 11'd528; y0 = 11'd300; x1 = 11'd490; y1 = 11'd250; end
			7'd39: begin x0 = 11'd490; y0 = 11'd250; x1 = 11'd440; y1 = 11'd212; end
			7'd40: begin x0 = 11'd440; y0 = 11'd212; x1 = 11'd382; y1 = 11'd188; end
			7'd41: begin x0 = 11'd382; y0 = 11'd188; x1 = 11'd320; y1 = 11'd180; end
			7'd42: begin x0 = 11'd320; y0 = 11'd180; x1 = 11'd258; y1 = 11'd188; end
			7'd43: begin x0 = 11'd258; y0 = 11'd188; x1 = 11'd200; y1 = 11'd212; end
			7'd44: begin x0 = 11'd200; y0 = 11'd212; x1 = 11'd150; y1 = 11'd250; end
			7'd45: begin x0 = 11'd150; y0 = 11'd250; x1 = 11'd112; y1 = 11'd300; end
			7'd46: begin x0 = 11'd112; y0 = 11'd300; x1 = 11'd88; y1 = 11'd358; end
			7'd47: begin x0 = 11'd88; y0 = 11'd358; x1 = 11'd80; y1 = 11'd420; end
			7'd48: begin x0 = 11'd620; y0 = 11'd420; x1 = 11'd610; y1 = 11'd342; end
			7'd49: begin x0 = 11'd610; y0 = 11'd342; x1 = 11'd580; y1 = 11'd270; end
			7'd50: begin x0 = 11'd580; y0 = 11'd270; x1 = 11'd532; y1 = 11'd208; end
			7'd51: begin x0 = 11'd532; y0 = 11'd208; x1 = 11'd470; y1 = 11'd160; end
			7'd52: begin x0 = 11'd470; y0 = 11'd160; x1 = 11'd398; y1 = 11'd130; end
			7'd53: begin x0 = 11'd398; y0 = 11'd130; x1 = 11'd320; y1 = 11'd120; end
			7'd54: begin x0 = 11'd320; y0 = 11'd120; x1 = 11'd242; y1 = 11'd130; end
			7'd55: begin x0 = 11'd242; y0 = 11'd130; x1 = 11'd170; y1 = 11'd160; end
			7'd56: begin x0 = 11'd170; y0 = 11'd160; x1 = 11'd108; y1 = 11'd208; end
			7'd57: begin x0 = 11'd108; y0 = 11'd208; x1 = 11'd60; y1 = 11'd270; end
			7'd58: begin x0 = 11'd60; y0 = 11'd270; x1 = 11'd30; y1 = 11'd342; end
			7'd59: begin x0 = 11'd30; y0 = 11'd342; x1 = 11'd20; y1 = 11'd420; end
			7'd60: begin x0 = 11'd20; y0 = 11'd420; x1 = 11'd620; y1 = 11'd420; end
			7'd61: begin x0 = 11'd320; y0 = 11'd420; x1 = 11'd580; y1 = 11'd270; end
			7'd62: begin x0 = 11'd320; y0 = 11'd420; x1 = 11'd470; y1 = 11'd160; end
			7'd63: begin x0 = 11'd320; y0 = 11'd420; x1 = 11'd320; y1 = 11'd120; end
			7'd64: begin x0 = 11'd320; y0 = 11'd420; x1 = 11'd170; y1 = 11'd160; end
			7'd65: begin x0 = 11'd320; y0 = 11'd420; x1 = 11'd60; y1 = 11'd270; end

			default: begin x0 = 11'd0; y0 = 11'd0; x1 = 11'd0; y1 = 11'd0; end
		endcase
			
	end
 
 endmodule // radar_drawer
