// Used claude to generate a module to display distance sensing on HEX 5-3 and on HEX2-0 displays the distance in cm
// HEX status: HEX5..HEX3 = red threshold in cm, HEX2..HEX0 = distance of the latest saved sample ("---" = no echo).
// The distance display is refreshed at most every HOLD_CYCLES so the digits are readable.
module radar_status #(parameter int HOLD_CYCLES = 12_500_000)(
    input  logic       clk, reset, sample_valid,
    input  logic [8:0] distance,
    input  logic [7:0] thr_cm,
    output logic [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5
);
    logic [24:0] hold_cnt;
    logic [8:0]  disp_dist;
    always_ff @(posedge clk) begin
        if (reset) begin hold_cnt <= '0; disp_dist <= '1; end
        else begin
            if (hold_cnt < HOLD_CYCLES) hold_cnt <= hold_cnt + 25'd1;
            if (sample_valid && hold_cnt >= HOLD_CYCLES) begin disp_dist <= distance; hold_cnt <= '0; end
        end
    end

    function automatic logic [6:0] seg(input logic [3:0] n);   // active-low, [6:0] = g f e d c b a
        case (n)
            4'd0: seg = 7'b1000000;  4'd1: seg = 7'b1111001;  4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;  4'd4: seg = 7'b0011001;  4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;  4'd7: seg = 7'b1111000;  4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;  default: seg = 7'b1111111;
        endcase
    endfunction
    localparam logic [6:0] DASH = 7'b0111111, BLANK = 7'b1111111;

    logic no_echo;
    assign no_echo = (disp_dist == 9'd511);
    always_comb begin
        HEX0 = no_echo ? DASH : seg(4'(disp_dist % 10));
        HEX1 = no_echo ? DASH : seg(4'((disp_dist / 10) % 10));
        HEX2 = no_echo ? DASH : ((disp_dist / 100 == 0) ? BLANK : seg(4'(disp_dist / 100)));
        HEX3 = (thr_cm / 100 == 0) ? BLANK : seg(4'(thr_cm / 100));
        HEX4 = seg(4'((thr_cm / 10) % 10));
        HEX5 = seg(4'(thr_cm % 10));
    end
endmodule
