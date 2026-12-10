/*This is the test bench for the line drawer module
This test bench tests the 8 required lines from the lab
There are also edge cases that I also test. 
I used smaller values to be able to see each point more clearly
but it works the same with larger values.
I use a bresenham algortihm calculator to compare my values 
to the ones outputted by the module.
*/
module line_drawer_tb();
	logic clk, reset;
	logic [10:0]	x0, y0, x1, y1;
	logic done;
	logic [10:0]	x, y;
	
	line_drawer dut(.*);
	
	initial clk = 0;
	always #10 clk = ~clk;
	
	task automatic reset_task();
		reset = 1; @(posedge clk); #1;
		reset = 0;
	endtask
	
	
	task automatic line(input int a0_x, a0_y, a1_x, a1_y);
		int i, ex, ey; 
		x0 = a0_x; y0 = a0_y; x1 = a1_x; y1 = a1_y;
		reset_task();
		
		@(posedge done);
		@(posedge clk); #1;
	endtask
	
	
	
	initial begin
		reset = 0; x0 = 0; y0 = 0; x1 = 0; y1 = 0; repeat(2) @(posedge clk);
		
		line(1,1, 12, 5); // lab example
		
		// 8 req lines
		line(1, 1, 11, 4); // gradual right donw
		line(1, 4, 11, 1); // right up
		line(11, 1, 1, 4); // gradual left down
		line(11, 4, 1, 1); // left up
		line(1, 1, 4, 11); // steep right down
		line(1, 11, 4, 1); // right up
		line(4, 1, 1, 11); // steep left down
		line(4, 11, 1, 1);// left up
		
		//edge case
		line(2,  2, 12,  2); // horizontal
		line(2,  2,  2, 12); // vertical
		line(2, 2, 9, 9); // diag
		line(9, 9, 2, 2); // reverse diag 
		line(0, 0, 5, 3); // origin
		line(0, 0, 2, 10); // orgin steep

		$stop;
	end
	
	

endmodule // line_drawer_tb