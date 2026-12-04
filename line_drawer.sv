/* Given two points on the screen this module draws a line between
 * those two points by coloring necessary pixels
 *
 * Inputs:
 *   clk    - should be connected to a 50 MHz clock
 *   reset  - resets the module and starts over the drawing process
 *	 x0 	- x coordinate of the first end point
 *   y0 	- y coordinate of the first end point
 *   x1 	- x coordinate of the second end point
 *   y1 	- y coordinate of the second end point
 *
 * Outputs:
 *   x 		- x coordinate of the pixel to color
 *   y 		- y coordinate of the pixel to color
 *   done	- flag that line has finished drawing
 *
 */
module line_drawer(clk, reset, x0, y0, x1, y1, x, y, done);
	input logic clk, reset;
	input logic [10:0]	x0, y0, x1, y1;
	output logic done;
	output logic [10:0]	x, y;
	
	/* You'll need to create some registers to keep track of things
	 * such as error and direction.
	 */
	
	// steepness check
	logic [10:0] abs_dx, abs_dy;
	logic is_steep;
	
	assign abs_dx   = (x1 > x0) ? (x1 - x0) : (x0 - x1);
	assign abs_dy   = (y1 > y0) ? (y1 - y0) : (y0 - y1);
	assign is_steep = (abs_dy > abs_dx);
	
	//Swap if steep
	logic [10:0] x0_s, y0_s, x1_s, y1_s;
	assign x0_s = is_steep ? y0 : x0;
	assign y0_s = is_steep ? x0 : y0;
	assign x1_s = is_steep ? y1 : x1;
	assign y1_s = is_steep ? x1 : y1;
	
	// Swap endpoints if drawing right-to-left
	logic flip;
	logic [10:0] x_start, y_start, x_end, y_end;
	assign flip = (x0_s > x1_s); 
	assign x_start = flip ? x1_s : x0_s;
	assign y_start = flip ? y1_s : y0_s;
	assign x_end   = flip ? x0_s : x1_s;
	assign y_end   = flip ? y0_s : y1_s;
	
	logic [10:0] deltax, deltay;
	logic up;   // y_step = +1 when 1, -1 when 0
	assign deltax = x_end - x_start;
	assign deltay = (y_end > y_start) ? (y_end - y_start) : (y_start - y_end);
	assign up 	  = (y_start < y_end);
	
	// registers for the inputs 
	logic signed [11:0] error;
	logic [10:0] cur_x, cur_y;          // position in the (possibly swapped) frame
	logic [10:0] x_end_r, deltax_r, deltay_r;
	logic        steep_r, up_r;

	// Next-error if we add deltay this cycle
	logic signed [11:0] err_add;
	assign err_add = error + $signed({1'b0, deltay_r});
	
	always_ff @(posedge clk) begin
		// YOUR CODE HERE
		if (reset) begin
			// store in registers
			steep_r  <= is_steep;
			up_r     <= up;
			x_end_r  <= x_end;
			deltax_r <= deltax;
			deltay_r <= deltay;
			cur_x    <= x_start;
			cur_y    <= y_start;
			error    <= -(deltax >> 1);
		end else if (!done) begin
			cur_x <= cur_x + 11'd1;
			if (err_add >= 0) begin
				cur_y <= up_r ? (cur_y + 11'd1) : (cur_y - 11'd1);
				error <= err_add - $signed({1'b0, deltax_r});
			end else begin
				error <= err_add;
			end
		end
	end  // always_ff
	
	// unswap 
	assign x    = steep_r ? cur_y : cur_x;
	assign y    = steep_r ? cur_x : cur_y;
	assign done = (cur_x == x_end_r);
	
endmodule  // line_drawer
