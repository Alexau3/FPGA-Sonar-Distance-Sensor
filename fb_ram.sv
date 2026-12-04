module fb_ram (
	input logic wclk, rclk, write_enable, wdata,
	input logic [10:0] wx, wy,
	input logic [9:0] rx,
	input logic [8:0] ry,
	output logic rdata
);
	
	logic mem [307199:0];
	logic pix;

	always_ff @(posedge wclk) begin
		if (write_enable) 
			mem[(wy<<9)+(wy<<7)+wx] <= wdata;
		pix <= mem[(ry<<9)+(ry<<7)+rx];
	end
	
	// always_ff @(posedge rclk) begin
	//	  pix <= mem[(ry<<9)+(ry<<7)+rx];
	// end

endmodule  // fb_ram