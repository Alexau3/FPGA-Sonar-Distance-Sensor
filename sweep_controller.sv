// Sweep controller (continuous sweep) - radar version.
//  - The servo never stops: servo_sweep_FSM steps once per servo frame (20 ms).
//  - The sensor free-runs: a new ping every PING_GAP_CYCLES (>= 60 ms) once the last one is done.
//  - Every FRAMES_PER_ANGLE frames an angle bin ends: the latest distance is reported as a sample
//    (angle_idx = bin, distance, sample_valid = write strobe).
//  - disp_idx / tick drive the on-screen sweep line (display_sweep_FSM): disp_idx = 0..200, tick = 1 cycle per frame.
//
// REQUIRES NUM_STEPS * FRAMES_PER_ANGLE = 400 (so disp_idx = frame position / 2 = 0..200, matching sweep_rom)
// and (MAX_P - MIN_P) / 400 a whole number (125_000 - 25_000) / 400 = 250.  Sweep = 400 frames = 8 s.
// stop = 1 freezes the servo and the sweep line at the current angle.
module sweep_controller #(
    parameter int PERIOD           = 1_000_000,   // 20 ms servo frame @ 50 MHz
    parameter int MIN_P            = 25_000,      // 0.5 ms
    parameter int MAX_P            = 125_000,     // 2.5 ms
    parameter int NUM_STEPS        = 100,         // angle bins 0..NUM_STEPS
    parameter int FRAMES_PER_ANGLE = 4,
    parameter int PING_GAP_CYCLES  = 3_000_000,   // 60 ms between pings
    parameter int TRIG_CYCLES      = 500,
    parameter int CM_CYCLES        = 2900,
    parameter int MAX_CM           = 400,
    parameter int WAIT_TIMEOUT     = 250_000
)(
    input  logic       clk, reset, stop, echo,
    output logic       pwm, trig,
    output logic [6:0] angle_idx,      // bin that just finished (0..NUM_STEPS)
    output logic [8:0] distance,       // cm, 511 = no echo
    output logic       sample_valid,   // 1 cycle
    output logic       sweep_end,      // 1 cycle at each end of the sweep
    output logic       dir_up,
    output logic [7:0] disp_idx,       // sweep-line position 0..200 (updated before tick)
    output logic       tick            // 1 cycle per servo frame (not while stopped)
);
    localparam int  SWEEP_MS = NUM_STEPS * FRAMES_PER_ANGLE * 1000 / 50;
    localparam int  POS_MAX  = NUM_STEPS * FRAMES_PER_ANGLE;
    localparam logic [19:0] CENTER = 20'((MIN_P + MAX_P) / 2);

    logic        frame_done, frame_tick, start, busy, sens_done;
    logic [8:0]  sens_dist, last_dist;
    logic [19:0] pulse_length, last_pulse;
    logic [6:0]  cur_idx;
    logic [8:0]  pos;                       // frames since the MIN end, 0..POS_MAX
    logic [7:0]  fc;
    logic [21:0] gap_cnt;
    logic        going_up;

    assign frame_tick = frame_done & ~stop;

    servo_sweep_FSM #(.MIN_PULSE(MIN_P), .MAX_PULSE(MAX_P), .SWEEP_MS(SWEEP_MS)) sweep (
        .clk(clk), .reset(reset), .period_done(frame_tick), .pulse_length(pulse_length)
    );

    servo_driver #(.PERIOD(PERIOD), .MIN_TICKS(MIN_P), .MAX_TICKS(MAX_P), .CENTER(CENTER)) servo (
        .clk(clk), .reset(reset), .pulse_tick(pulse_length), .PWM_signal(pwm), .frame_end(frame_done)
    );

    sensor_driver #(.TRIG_CYCLES(TRIG_CYCLES), .CM_CYCLES(CM_CYCLES),
                    .MAX_CM(MAX_CM), .WAIT_TIMEOUT(WAIT_TIMEOUT)) sensor (
        .clk(clk), .reset(reset), .start(start), .echo(echo),
        .trig(trig), .done(sens_done), .distance(sens_dist)
    );

    // free-running sensor: ping every PING_GAP_CYCLES, only when the last ping is finished
    always_ff @(posedge clk) begin
        if (reset) begin
            start <= 1'b0;  busy <= 1'b0;  gap_cnt <= '0;  last_dist <= '1;
        end else begin
            start <= 1'b0;
            if (gap_cnt < PING_GAP_CYCLES) gap_cnt <= gap_cnt + 22'd1;
            if (sens_done) begin
                busy      <= 1'b0;
                last_dist <= sens_dist;
            end else if (!busy && gap_cnt >= PING_GAP_CYCLES - 1) begin
                start   <= 1'b1;
                busy    <= 1'b1;
                gap_cnt <= '0;
            end
        end
    end

    // direction from the pulse width
    always_comb begin
        going_up = dir_up;
        if      (pulse_length > last_pulse) going_up = 1'b1;
        else if (pulse_length < last_pulse) going_up = 1'b0;
    end

    // angle bins, sweep-line position, tick for the display
    always_ff @(posedge clk) begin
        if (reset) begin
            last_pulse   <= CENTER;
            cur_idx      <= 7'(NUM_STEPS / 2);
            pos          <= 9'(POS_MAX / 2);
            fc           <= '0;
            dir_up       <= 1'b1;
            angle_idx    <= '0;
            distance     <= '1;
            sample_valid <= 1'b0;
            sweep_end    <= 1'b0;
            tick         <= 1'b0;
        end else begin
            sample_valid <= 1'b0;
            sweep_end    <= 1'b0;
            tick         <= frame_tick;      // one cycle after pos / disp_idx update
            if (frame_tick) begin
                last_pulse <= pulse_length;
                dir_up     <= going_up;

                if (pulse_length > last_pulse)      begin if (pos < POS_MAX) pos <= pos + 9'd1; end
                else if (pulse_length < last_pulse) begin if (pos > 0)       pos <= pos - 9'd1; end

                if (fc == FRAMES_PER_ANGLE - 1) begin
                    fc           <= '0;
                    angle_idx    <= cur_idx;
                    distance     <= last_dist;
                    sample_valid <= 1'b1;
                    if (going_up) begin if (cur_idx < NUM_STEPS) cur_idx <= cur_idx + 7'd1; end
                    else          begin if (cur_idx > 0)         cur_idx <= cur_idx - 7'd1; end
                end else
                    fc <= fc + 8'd1;

                // re-sync at the ends so bins and the display line always match the real angle
                if (pulse_length >= MAX_P) begin
                    cur_idx <= 7'(NUM_STEPS);  fc <= '0;  pos <= 9'(POS_MAX);  sweep_end <= 1'b1;
                end else if (pulse_length <= MIN_P) begin
                    cur_idx <= 7'd0;           fc <= '0;  pos <= 9'd0;         sweep_end <= 1'b1;
                end
            end
        end
    end

    assign disp_idx = 8'(pos >> 1);
endmodule // sweep_controller
