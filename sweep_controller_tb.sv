`timescale 1ns/1ps
module sweep_controller_tb;
    // Scaled: 1000-cycle frames, pulse 100..500 (STEP = 1), 100 bins x 4 frames = 400 frames per sweep
    localparam CMC = 10;
    logic clk = 0, reset = 1, stop = 0, echo = 0;
    logic pwm, trig, sample_valid, sweep_end, dir_up, tick;
    logic [6:0] angle_idx;
    logic [8:0] distance;
    logic [7:0] disp_idx;

    sweep_controller #(.PERIOD(1000), .MIN_P(100), .MAX_P(500), .NUM_STEPS(100), .FRAMES_PER_ANGLE(4),
                       .PING_GAP_CYCLES(1500), .TRIG_CYCLES(5), .CM_CYCLES(CMC), .MAX_CM(200),
                       .WAIT_TIMEOUT(200)) dut (.*);
    always #5 clk = ~clk;

    // Fake HC-SR04: object at 10 + angle position (10..110 cm)
    int d;
    always @(negedge trig) if (!reset) begin
        d = 10 + (dut.pulse_length - 100) / 4;
        repeat (3) @(posedge clk);
        echo <= 1;
        repeat (d * CMC + CMC/2) @(posedge clk);
        echo <= 0;
    end

    int errors = 0, samples = 0, ticks = 0, ends = 0, armed_ticks = 0, tick_at_stop = 0;
    bit armed = 0;
    logic [19:0] pl_d, pl_dd;
    always @(posedge clk) begin pl_dd <= pl_d; pl_d <= dut.pulse_length; end

    task check(bit c, string m); if (!c) begin errors++; $display("FAIL: %s @%0t", m, $time); end endtask

    always @(posedge clk) begin
        if (sweep_end) begin ends++; armed = 1; end
        if (sample_valid) samples++;
        if (tick) begin
            ticks++;
            if (armed) begin
                int exp_i, diff;
                armed_ticks++;
                exp_i = (int'(pl_dd) - 100) / 2;      // position that was just commanded (before the FSM update)
                diff = int'(disp_idx) - exp_i;
                check(diff >= -1 && diff <= 1, $sformatf("disp_idx %0d vs expected %0d (pulse %0d)", disp_idx, exp_i, pl_dd));
                check(disp_idx <= 200, "disp_idx <= 200");
            end
        end
    end

    int t0, e0;
    initial begin
        repeat (5) @(posedge clk); reset = 0;
        wait (ends >= 4 && armed_ticks >= 1000);
        // ends should be spaced 400 ticks apart: 4 ends -> >= 1200 ticks after the first
        check(ticks >= 1200, "enough ticks");
        // stop freezes ticks and disp_idx
        stop = 1; repeat (200) @(posedge clk);
        t0 = ticks; e0 = disp_idx;
        repeat (20000) @(posedge clk);
        check(ticks == t0, "ticks while stopped");
        check(int'(disp_idx) == e0, "disp_idx frozen while stopped");
        stop = 0; repeat (5000) @(posedge clk);
        check(ticks > t0, "ticks resume");
        if (errors == 0) $display("ALL TESTS PASSED (%0d ticks, %0d samples, %0d sweep ends)", ticks, samples, ends);
        else $display("%0d ERRORS", errors);
        $finish;
    end
    initial begin #4_000_000_000; $display("TIMEOUT"); $finish; end
endmodule
