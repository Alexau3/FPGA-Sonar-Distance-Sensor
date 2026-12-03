module sensor_driver_top (
    input  logic        CLOCK_50,
    input  logic [3:0]  KEY,
    inout  wire  [35:0] GPIO_0,
    output logic [6:0]  HEX0, HEX1, HEX2,
	 output logic [4:0] LEDR
);
    logic reset, start, done, trig, echo;
    logic [8:0]  distance, shown;
    logic [21:0] tick;
	 logic echo_seen;
	 logic e1, e2;
logic [21:0] width;
logic seen_short, seen_1ms, seen_25ms;

    assign reset     = ~KEY[0];
    assign GPIO_0[31] = trig;
    assign GPIO_0[29] = 1'bz;      // echo input, via divider
    assign echo      = GPIO_0[29];
		
    // one start pulse every 60 ms
    always_ff @(posedge CLOCK_50) begin
	 e1 <= echo;  e2 <= e1;                  // synchronize
    if (reset) begin
        width <= '0;
        seen_short <= 1'b0;  seen_1ms <= 1'b0;  seen_25ms <= 1'b0;
    end else if (e2) begin
        if (width != '1)        width <= width + 1'b1;
        if (width == 50_000)    seen_1ms  <= 1'b1;   // echo lasted over 1 ms
        if (width == 1_250_000) seen_25ms <= 1'b1;   // echo lasted over 25 ms
    end else begin
        if (width != 0 && width < 2_500) seen_short <= 1'b1;  // pulse under 50 µs
        width <= '0;
    end
        if (reset || tick == 3_000_000 - 1) tick <= '0;
        else                                tick <= tick + 1'b1;
        start <= (tick == 0);
		  if (reset)     echo_seen <= 1'b0;
		  else if (echo) echo_seen <= 1'b1;
		  
    end

    sensor_driver drv (.clk(CLOCK_50), .reset, .start, .echo,
                       .trig, .done, .distance);

    always_ff @(posedge CLOCK_50)
        if (done) shown <= distance;

    function automatic logic [6:0] hex7(input logic [3:0] d);
        case (d)
            0: return 7'b1000000;  1: return 7'b1111001;
            2: return 7'b0100100;  3: return 7'b0110000;
            4: return 7'b0011001;  5: return 7'b0010010;
            6: return 7'b0000010;  7: return 7'b1111000;
            8: return 7'b0000000;  9: return 7'b0010000;
            default: return 7'b1111111;
        endcase
    endfunction

    logic none;
    assign none = (shown == 9'd511);
    assign HEX2 = none ? 7'b0111111 : hex7(shown / 100);
    assign HEX1 = none ? 7'b0111111 : hex7((shown / 10) % 10);
    assign HEX0 = none ? 7'b0111111 : hex7(shown % 10);
	 assign LEDR[0] = echo_seen;   // has echo EVER gone high?
	 assign LEDR[1] = echo;        // live echo level
	 assign LEDR[2] = seen_short;
assign LEDR[3] = seen_1ms;
assign LEDR[4] = seen_25ms;
	 
endmodule
