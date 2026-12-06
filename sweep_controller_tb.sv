
//Asked claude to generate a test bench for the sweep control module
`timescale 1ns/1ps
module sweep_controller_tb;
    // Scaled: 1000-cycle frames, pulse 50..150, 25 bins x 4 frames (STEP = 1), fast sensor
    localparam CMC = 10;
    logic clk = 0, reset = 1, stop = 0, echo = 0;
    logic pwm, trig, sample_valid, sweep_end, dir_up;
    logic [6:0] angle_idx;
    logic [8:0] distance;

    sweep_controller #(.PERIOD(1000), .MIN_P(50), .MAX_P(150), .NUM_STEPS(25), .FRAMES_PER_ANGLE(4),
                       .PING_GAP_CYCLES(1500), .TRIG_CYCLES(5), .CM_CYCLES(CMC), .MAX_CM(40),
                       .WAIT_TIMEOUT(200)) dut (.*);

    always #5 clk = ~clk;

    // Fake HC-SR04: object distance follows the servo angle (10..35 cm)
    int d;
    always @(negedge trig) if (!reset) begin
        d = 10 + (dut.pulse_length - 50) / 4;
        repeat (3) @(posedge clk);
        echo <= 1;
        repeat (d * CMC + CMC/2) @(posedge clk);
        echo <= 0;
    end

    int errors = 0, samples = 0, prev_idx = -1, armed_samples = 0, ends = 0, frozen = 0;
    bit armed = 0, stopped = 0;
    bit seen [0:25];
    initial for (int i = 0; i <= 25; i++) seen[i] = 0;
    task check(bit c, string m);
        if (!c) begin errors++; $display("FAIL: %s @%0t", m, $time); end
    endtask

    always @(posedge clk) begin
        if (sweep_end) begin ends++; armed = 1; end
        if (sample_valid) begin
            samples++;
            if (stopped) frozen++;
            if (armed) begin
                int di, err;
                armed_samples++;
                seen[angle_idx] = 1;
                di = int'(angle_idx) - prev_idx;
                if (prev_idx >= 0) check(di >= -1 && di <= 1, $sformatf("idx jumped %0d->%0d", prev_idx, angle_idx));
                err = int'(distance) - (10 + int'(angle_idx));
                check(err >= -2 && err <= 2, $sformatf("distance %0d for idx %0d", distance, angle_idx));
            end
            prev_idx = angle_idx;
        end
    end

    int n0;
    initial begin
        repeat (5) @(posedge clk); reset = 0;
        wait (ends >= 5 && armed_samples >= 120);
        for (int i = 0; i <= 25; i++) check(seen[i], $sformatf("idx %0d never written", i));
        stop = 1; stopped = 1;
        repeat (3000) @(posedge clk);
        n0 = samples;
        repeat (30000) @(posedge clk);
        check(samples == n0, "samples while stopped");
        stop = 0; stopped = 0;
        wait (samples >= n0 + 5);
        if (errors == 0) $display("ALL TESTS PASSED (%0d samples, %0d sweep ends)", samples, ends);
        else $display("%0d ERRORS", errors);
        $finish;
    end
    initial begin #3_000_000_000; $display("TIMEOUT"); $finish; end
endmodule