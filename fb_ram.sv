// 640 x 480 one-bit framebuffer.
// FIX: the original computed (wy<<9)+(wy<<7)+wx with 11-bit operands, so the index expression was only
// 11 bits wide and the address wrapped (everything landed in the top few rows). The address is now built
// in 19 bits (0..307199).
module fb_ram (
	input logic wclk, rclk, write_enable, wdata,
	input logic [10:0] wx, wy,
	input logic [9:0] rx,
	input logic [8:0] ry,
	output logic rdata
);
	logic mem [307199:0];
	logic pix;
	logic [18:0] waddr, raddr;

	assign waddr = ({8'b0, wy} << 9) + ({8'b0, wy} << 7) + {8'b0, wx};   // wy*640 + wx
	assign raddr = ({10'b0, ry} << 9) + ({10'b0, ry} << 7) + {9'b0, rx}; // ry*640 + rx

	always_ff @(posedge wclk) begin
		if (write_enable)
			mem[waddr] <= wdata;
		pix <= mem[raddr];
	end

	assign rdata = pix;
endmodule  // fb_ram
