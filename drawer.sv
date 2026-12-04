/* Draws a star by feeding 10 line segments, one at a time, to a line_drawer.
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
 module drawer#(parameter int ID_BITS = 6, parameter int LAST = 9)(
	input logic clk, reset, start, line_done, step,
	output logic line_reset,
	output logic [10:
	0] x0, y0, x1, y1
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
	
	always_comb begin
		case(id)
//			4'd0:    begin x0 = 320; y0 = 40;  x1 = 370; y1 = 190; end
//			4'd1:    begin x0 = 320; y0 = 40;  x1 = 270; y1 = 190; end
//			4'd2:    begin x0 = 120; y0 = 190; x1 = 270; y1 = 190; end
//			4'd3:    begin x0 = 120; y0 = 190; x1 = 220; y1 = 290; end
//			4'd4:    begin x0 = 170; y0 = 440; x1 = 220; y1 = 290; end
//			4'd5:    begin x0 = 170; y0 = 440; x1 = 320; y1 = 340; end
//			4'd6:    begin x0 = 320; y0 = 340; x1 = 470; y1 = 440; end
//			4'd7:    begin x0 = 420; y0 = 290; x1 = 470; y1 = 440; end
//			4'd8:    begin x0 = 520; y0 = 190; x1 = 420; y1 = 290; end
//			4'd9:    begin x0 = 370; y0 = 190; x1 = 520; y1 = 190; end
//			default: begin x0 = 0;   y0 = 0;   x1 = 0;   y1 = 0;   end
			
			6'd0: begin x0 = 11'd240; y0 = 11'd330; x1 = 11'd110; y1 = 11'd230; end
			6'd1: begin x0 = 11'd110; y0 = 11'd230; x1 = 11'd199; y1 = 11'd212; end
			6'd2: begin x0 = 11'd199; y0 = 11'd212; x1 = 11'd170; y1 = 11'd90; end
			6'd3: begin x0 = 11'd170; y0 = 11'd90; x1 = 11'd274; y1 = 11'd157; end
			6'd4: begin x0 = 11'd274; y0 = 11'd157; x1 = 11'd320; y1 = 11'd40; end
			6'd5: begin x0 = 11'd320; y0 = 11'd40; x1 = 11'd366; y1 = 11'd157; end
			6'd6: begin x0 = 11'd366; y0 = 11'd157; x1 = 11'd470; y1 = 11'd90; end
			6'd7: begin x0 = 11'd470; y0 = 11'd90; x1 = 11'd441; y1 = 11'd212; end
			6'd8: begin x0 = 11'd441; y0 = 11'd212; x1 = 11'd530; y1 = 11'd230; end
			6'd9: begin x0 = 11'd530; y0 = 11'd230; x1 = 11'd400; y1 = 11'd330; end
			6'd10: begin x0 = 11'd240; y0 = 11'd330; x1 = 11'd255; y1 = 11'd400; end
			6'd11: begin x0 = 11'd255; y0 = 11'd400; x1 = 11'd320; y1 = 11'd440; end
			6'd12: begin x0 = 11'd320; y0 = 11'd440; x1 = 11'd385; y1 = 11'd400; end
			6'd13: begin x0 = 11'd385; y0 = 11'd400; x1 = 11'd400; y1 = 11'd330; end
			6'd14: begin x0 = 11'd240; y0 = 11'd330; x1 = 11'd290; y1 = 11'd300; end
			6'd15: begin x0 = 11'd290; y0 = 11'd300; x1 = 11'd350; y1 = 11'd300; end
			6'd16: begin x0 = 11'd350; y0 = 11'd300; x1 = 11'd400; y1 = 11'd330; end
			6'd17: begin x0 = 11'd320; y0 = 11'd225; x1 = 11'd340; y1 = 11'd233; end
			6'd18: begin x0 = 11'd340; y0 = 11'd233; x1 = 11'd348; y1 = 11'd255; end
			6'd19: begin x0 = 11'd348; y0 = 11'd255; x1 = 11'd340; y1 = 11'd277; end
			6'd20: begin x0 = 11'd340; y0 = 11'd277; x1 = 11'd320; y1 = 11'd285; end
			6'd21: begin x0 = 11'd320; y0 = 11'd285; x1 = 11'd300; y1 = 11'd277; end
			6'd22: begin x0 = 11'd300; y0 = 11'd277; x1 = 11'd292; y1 = 11'd255; end
			6'd23: begin x0 = 11'd292; y0 = 11'd255; x1 = 11'd300; y1 = 11'd233; end
			6'd24: begin x0 = 11'd300; y0 = 11'd233; x1 = 11'd320; y1 = 11'd225; end
			6'd25: begin x0 = 11'd300; y0 = 11'd277; x1 = 11'd290; y1 = 11'd300; end
			6'd26: begin x0 = 11'd340; y0 = 11'd277; x1 = 11'd350; y1 = 11'd300; end
			6'd27: begin x0 = 11'd312; y0 = 11'd255; x1 = 11'd320; y1 = 11'd272; end
			6'd28: begin x0 = 11'd320; y0 = 11'd272; x1 = 11'd328; y1 = 11'd255; end
			6'd29: begin x0 = 11'd328; y0 = 11'd255; x1 = 11'd312; y1 = 11'd255; end
			6'd30: begin x0 = 11'd306; y0 = 11'd245; x1 = 11'd310; y1 = 11'd245; end
			6'd31: begin x0 = 11'd330; y0 = 11'd245; x1 = 11'd334; y1 = 11'd245; end
			6'd32: begin x0 = 11'd295; y0 = 11'd425; x1 = 11'd295; y1 = 11'd465; end
			6'd33: begin x0 = 11'd345; y0 = 11'd425; x1 = 11'd345; y1 = 11'd465; end
			6'd34: begin x0 = 11'd295; y0 = 11'd465; x1 = 11'd275; y1 = 11'd475; end
			6'd35: begin x0 = 11'd295; y0 = 11'd465; x1 = 11'd315; y1 = 11'd475; end
			6'd36: begin x0 = 11'd345; y0 = 11'd465; x1 = 11'd325; y1 = 11'd475; end
			6'd37: begin x0 = 11'd345; y0 = 11'd465; x1 = 11'd365; y1 = 11'd475; end
			
			default: begin x0 = 11'd0; y0 = 11'd0; x1 = 11'd0; y1 = 11'd0; end
		endcase
			
	end
 
 endmodule // star_drawer