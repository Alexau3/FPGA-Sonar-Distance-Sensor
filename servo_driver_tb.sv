`timescale 1ms / 1ns
// Used claude to generate this test bench verified by hand before checking on hardware. 
// Testbench for servo_driver.
// Timing is scaled so the waveform reads like the real servo signal:
// a 2 us clock (instead of 20 ns) and parameters 100x smaller, so
// 1 simulated ms = 1 ms of real servo timing and 20 ms frames show up
// as 20 ms in the waveform.
module servo_driver_tb;

    localparam int  PERIOD  = 10_000;   // 20 ms frame
    localparam int  MIN_T   = 500;      // 1.0 ms -> 0 degrees
    localparam int  MAX_T   = 1_000;    // 2.0 ms -> 180 degrees
    localparam int  CTR_T   = 750;      // 1.5 ms -> 90 degrees
    localparam real TICK_MS = 0.002;    // one clock cycle = 2 us = 0.002 ms

    logic        clk = 1'b0, reset = 1'b1;
    logic [19:0] pulse_tick = CTR_T;
    logic        PWM_signal;
	 logic frame_done;
    servo_driver #(.PERIOD(PERIOD), .MIN_TICKS(MIN_T),
                   .MAX_TICKS(MAX_T), .CENTER(CTR_T))
        dut (.*);

    always #0.001 clk = ~clk;           // 1 us half period = 2 us period

    // ---- measure PWM pulse width and frame period (in ms) ----
    real t_rise = 0.0, prev_rise = -1.0;
    real last_width = 0.0, last_period = 0.0;

    always @(posedge PWM_signal) begin
        t_rise = $realtime;
        if (prev_rise >= 0.0) last_period = t_rise - prev_rise;
        prev_rise = t_rise;
    end

    always @(negedge PWM_signal)
        last_width = $realtime - t_rise;

    // ---- checking helpers ----
    int errors = 0;

    task automatic check(input string name, input real got, input real want);
        real diff;
        diff = (got > want) ? (got - want) : (want - got);
        if (diff < 0.0021)               // within one clock cycle
            $display("PASS  %s: %0.3f ms", name, got);
        else begin
            $display("FAIL  %s: got %0.3f ms, expected %0.3f ms", name, got, want);
            errors++;
        end
    endtask

    // command an angle (0..180) and check the pulse after it has latched
    task automatic go_to(input int angle);
        int ticks;
        ticks = MIN_T + (angle * (MAX_T - MIN_T)) / 180;
        pulse_tick <= ticks;
        repeat (2 * PERIOD) @(posedge clk);   // new width latches at next frame end
        check($sformatf("%3d deg (%0d ticks)", angle, ticks),
              last_width, ticks * TICK_MS);
    endtask

    initial begin
        repeat (5) @(posedge clk);
        reset <= 1'b0;

        // 1) after reset the servo should sit at center (90 degrees)
        @(negedge PWM_signal);
        @(posedge clk);
        check("center after reset", last_width, CTR_T * TICK_MS);

        // 2) sweep 0 -> 180 degrees, then back
        $display("--- sweep 0 to 180 degrees ---");
        for (int a = 0; a <= 180; a += 45) go_to(a);
        $display("--- sweep 180 to 0 degrees ---");
        for (int a = 180; a >= 0; a -= 45) go_to(a);

        // 3) out-of-range requests must be clamped
        $display("--- clamping ---");
        pulse_tick <= 200;
        repeat (2 * PERIOD) @(posedge clk);
        check("below min, clamped to 0 deg", last_width, MIN_T * TICK_MS);
        pulse_tick <= 1500;
        repeat (2 * PERIOD) @(posedge clk);
        check("above max, clamped to 180 deg", last_width, MAX_T * TICK_MS);

        // 4) changing pulse_tick mid-pulse must not corrupt that pulse
        $display("--- latch: change during a pulse ---");
        pulse_tick <= MIN_T;
        repeat (2 * PERIOD) @(posedge clk);
        @(posedge PWM_signal);
        repeat (100) @(posedge clk);
        pulse_tick <= MAX_T;                  // changed while the pulse is high
        @(negedge PWM_signal);
        @(posedge clk);
        check("pulse hit by change (old width)", last_width, MIN_T * TICK_MS);
        @(negedge PWM_signal);
        @(posedge clk);
        check("next pulse (new width)", last_width, MAX_T * TICK_MS);

        // 5) frame period
        check("frame period", last_period, PERIOD * TICK_MS);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $stop;
    end

endmodule
