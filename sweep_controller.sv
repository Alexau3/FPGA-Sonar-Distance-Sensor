module sweep_controller#(
	parameter int PERIOD          = 1_000_000,   // 20 ms servo frame @ 50 MHz
	parameter int MIN_P           = 25_000,      // 0.5 ms
	parameter int MAX_P           = 120_000,     // 2.4 ms
	parameter int NUM_STEPS       = 95,          // angle bins (index 0..NUM_STEPS)
	parameter int FRAMES_PER_ANGLE= 4,           // servo frames spent on each angle
	parameter int PING_GAP_CYCLES = 3_000_000,   // 60 ms between pings
	parameter int TRIG_CYCLES     = 500, // 10us
	parameter int CM_CYCLES       = 2900, //cycles for 1 cm
	parameter int MAX_CM          = 400, // max distance of sensor
	parameter int WAIT_TIMEOUT    = 250_000 // 5ms
)(
	input  logic       clk, reset, stop, echo,
	output logic       pwm, trig,
	output logic [6:0] angle_idx,      // RAM address
	output logic [8:0] distance,       // RAM data (cm, 511 = no echo)
	output logic       sample_valid,   // RAM write enable (1 cycle)
	output logic       sweep_end,      // 1 cycle at each end of the sweep
	output logic       dir_up
);
	localparam int  SWEEP_MS = 8000; //8 second sweep
	localparam logic [19:0] CENTER = 20'((MIN_P + MAX_P) / 2);
	
	logic        frame_done, frame_tick, start, busy, sens_done;
	logic [8:0]  sens_dist, last_dist;
	logic [19:0] pulse_length, last_pulse;
	logic [6:0]  cur_idx;
	logic [7:0]  fc;                         // frames counted in the current angle bin
	logic [21:0] gap_cnt;
	logic        going_up;
	assign frame_tick = frame_done & ~stop;
	servo_sweep_FSM #(.MIN_PULSE(MIN_P), .MAX_PULSE(MAX_P), .SWEEP_MS(SWEEP_MS)) sweep (
		.clk(clk),
		.reset(reset),
		.period_done(frame_tick),
		.pulse_length(pulse_length)						
	);
	
	servo_driver #(.PERIOD(PERIOD), .MIN_TICKS(MIN_P), .MAX_TICKS(MAX_P), .CENTER(CENTER)) servo(
		.clk(clk),
		.reset(reset), 
		.pulse_tick(pulse_length), 
		.PWM_signal(pwm), 
		.frame_end(frame_done)
	);
	
	sensor_driver #(.TRIG_CYCLES(TRIG_CYCLES), .CM_CYCLES(CM_CYCLES), .MAX_CM(MAX_CM), .WAIT_TIMEOUT(WAIT_TIMEOUT)) sensor (
		.clk(clk), 
		.reset(reset), 
		.start(start), 
		.echo(echo),
		.trig(trig), 
		.done(sens_done), 
		.distance(sens_dist)
    );
	 
	 // this ff block sends a ping every 60 ms to keep the newest distance from the sensor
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
	 
	 // this is used to keep track of the direction of the sweeping
	 // used to access the RAM
	 always_comb begin
        going_up = dir_up;
        if      (pulse_length > last_pulse) going_up = 1'b1;
        else if (pulse_length < last_pulse) going_up = 1'b0;
    end
	 
	 // This block writes the newest distance to the RAM every 4 frames. 
	 always_ff @(posedge clk) begin
        if (reset) begin
            last_pulse   <= CENTER;// start at the center 
            cur_idx      <= 7'(NUM_STEPS / 2);
            fc           <= '0;
            dir_up       <= 1'b1;
            angle_idx    <= '0;
            distance     <= '1;
            sample_valid <= 1'b0;
            sweep_end    <= 1'b0;
        end else begin
            sample_valid <= 1'b0;
            sweep_end    <= 1'b0;
            if (frame_tick) begin
                last_pulse <= pulse_length;
                dir_up     <= going_up;

                if (fc == FRAMES_PER_ANGLE-1) begin
                    fc           <= '0;
                    angle_idx    <= cur_idx; // bin that just finished
                    distance     <= last_dist;
                    sample_valid <= 1'b1;
                    if (going_up) begin if (cur_idx < NUM_STEPS) cur_idx <= cur_idx + 7'd1; end
                    else          begin if (cur_idx > 0)         cur_idx <= cur_idx - 7'd1; end
                end else
                    fc <= fc + 8'd1;

                // re-sync at the ends so the bins always line up with the real angle
                if (pulse_length >= MAX_P) begin
                    cur_idx <= 7'(NUM_STEPS);  fc <= '0;  sweep_end <= 1'b1;
                end else if (pulse_length <= MIN_P) begin
                    cur_idx <= 7'd0;           fc <= '0;  sweep_end <= 1'b1;
                end
            end
        end
    end

endmodule // sweep_controller