// Hardware test: servo sweep + ultrasonic sensor, distance shown on the HEX displays.
//   KEY[0]       reset (active-low)
//   SW[0]        stop: 1 = servo holds its angle (sensor keeps pinging, display freezes)
//   HEX2..HEX0   distance in cm of the latest saved sample ("---" = no echo)
//   HEX5..HEX4   angle index (0..95) that sample belongs to
//   LEDR[0] stop, [1] servo PWM, [2] trig, [3] echo (raw pin), [4] toggles on every sample, [5] sweeping up
//   GPIO_0[SERVO_PIN] servo signal   GPIO_0[TRIG_PIN] sensor TRIG   GPIO_0[ECHO_PIN] sensor ECHO (input!)
module sweep_controller_top #(
    parameter int PERIOD           = 1_000_000,
    parameter int MIN_P            = 25_000,
    parameter int MAX_P            = 120_000,
    parameter int NUM_STEPS        = 95,
    parameter int FRAMES_PER_ANGLE = 4,
    parameter int PING_GAP_CYCLES  = 3_000_000,
    parameter int TRIG_CYCLES      = 500,
    parameter int CM_CYCLES        = 2900,
    parameter int MAX_CM           = 400,
    parameter int WAIT_TIMEOUT     = 250_000,
    parameter int HOLD_CYCLES      = 12_500_000,  // display refreshes at most every 0.25 s
    parameter int SERVO_PIN        = 27,
    parameter int TRIG_PIN         = 31,
    parameter int ECHO_PIN         = 29
)(
    input  logic        CLOCK_50,
    input  logic [3:0]  KEY,
    input  logic [9:0]  SW,
    output logic [9:0]  LEDR,
    output logic [6:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
    inout  wire  [35:0] GPIO_0
);
    logic reset, stop, echo, pwm, trig;
    logic [6:0] angle_idx;
    logic [8:0] distance;
    logic sample_valid, sweep_end, dir_up;

    assign reset = ~KEY[0];
    assign stop  = SW[0];
    assign echo  = GPIO_0[ECHO_PIN];

    sweep_controller #(
        .PERIOD(PERIOD), .MIN_P(MIN_P), .MAX_P(MAX_P), .NUM_STEPS(NUM_STEPS),
        .FRAMES_PER_ANGLE(FRAMES_PER_ANGLE), .PING_GAP_CYCLES(PING_GAP_CYCLES),
        .TRIG_CYCLES(TRIG_CYCLES), .CM_CYCLES(CM_CYCLES), .MAX_CM(MAX_CM), .WAIT_TIMEOUT(WAIT_TIMEOUT)
    ) ctrl (
        .clk(CLOCK_50), .reset(reset), .stop(stop), .echo(echo),
        .pwm(pwm), .trig(trig),
        .angle_idx(angle_idx), .distance(distance),
        .sample_valid(sample_valid), .sweep_end(sweep_end), .dir_up(dir_up)
    );

    // GPIO: drive servo + trig, leave everything else (including echo) as inputs
    genvar g;
    generate
        for (g = 0; g < 36; g++) begin : gpio
            if      (g == SERVO_PIN) assign GPIO_0[g] = pwm;
            else if (g == TRIG_PIN)  assign GPIO_0[g] = trig;
            else                     assign GPIO_0[g] = 1'bz;
        end
    endgenerate

    // Latch a sample for the display at most every HOLD_CYCLES so the digits are readable
    logic [24:0] hold_cnt;
    logic [8:0]  disp_dist;
    logic [6:0]  disp_idx;
    logic        sample_led;
    always_ff @(posedge CLOCK_50) begin
        if (reset) begin
            hold_cnt <= '0;  disp_dist <= '1;  disp_idx <= '0;  sample_led <= 1'b0;
        end else begin
            if (hold_cnt < HOLD_CYCLES) hold_cnt <= hold_cnt + 25'd1;
            if (sample_valid) sample_led <= ~sample_led;
            if (sample_valid && hold_cnt >= HOLD_CYCLES) begin
                disp_dist <= distance;
                disp_idx  <= angle_idx;
                hold_cnt  <= '0;
            end
        end
    end

    // Decimal digits
    logic [3:0] d_h, d_t, d_o, a_t, a_o;
    logic no_echo;
    assign no_echo = (disp_dist == 9'd511);
    assign d_h = 4'(disp_dist / 100);
    assign d_t = 4'((disp_dist / 10) % 10);
    assign d_o = 4'(disp_dist % 10);
    assign a_t = 4'(disp_idx / 10);
    assign a_o = 4'(disp_idx % 10);

    // 7-segment, active-low, bit order [6:0] = g f e d c b a
    function automatic logic [6:0] seg(input logic [3:0] n);
        case (n)
            4'd0: seg = 7'b1000000;  4'd1: seg = 7'b1111001;  4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;  4'd4: seg = 7'b0011001;  4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;  4'd7: seg = 7'b1111000;  4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;  default: seg = 7'b1111111;
        endcase
    endfunction

    localparam logic [6:0] DASH = 7'b0111111;
    localparam logic [6:0] BLANK = 7'b1111111;

    always_comb begin
        HEX0 = no_echo ? DASH : seg(d_o);
        HEX1 = no_echo ? DASH : seg(d_t);
        HEX2 = no_echo ? DASH : ((d_h == 0) ? BLANK : seg(d_h));
        HEX3 = BLANK;
        HEX4 = seg(a_o);
        HEX5 = seg(a_t);
    end

    assign LEDR = {4'b0, dir_up, sample_led, echo, trig, pwm, stop};
endmodule
