/* This module can control the speed a which the line drawer
module draws each line segment. The user can select one of 4 different
speeds to use which can increase or decrease the speed at which each line
segment is drawn. The module will send a pulse when a threshold of clk cycles is met. 

inputs:
clk, reset   - reset the count
clk_sel      - uses the switches to select which speed to pulse at

outputs:
pulse       - The pulse used to send to the line drawer to get a line seg on screen.
*/
module draw_speed (
	input  logic clk, reset,
	input  logic [1:0] clk_sel,
	output logic pulse
	);
	logic [25:0] count;
	logic [25:0] div_clk;
	
	always_comb begin // case statement to choose draw speed
		case(clk_sel)
			2'b00: div_clk = 1;
			2'b01: div_clk = 10_000_000;
			2'b10: div_clk = 25_000_000;
			2'b11: div_clk = 40_000_000;
		endcase
	end

// incrementer
	// keeps track of count
	// counts up to a selected threshold and sends a pulse.
	always_ff @(posedge clk) begin 
		pulse <= 1'b0;
	  if (reset) begin
			count <= '0;
	  end else begin
			if (count >= div_clk - 1) begin
				 count <= '0;
				 pulse <= 1'b1;
			end
			else begin
				 count <= count + 1'b1;
			end
	  end
	end

endmodule // draw speed