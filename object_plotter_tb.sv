// Used claude to write a test bench for the object plotter
`timescale 1ns/1ps
module object_plotter_tb;
    logic clk = 0, reset = 1, ready = 1, sample_valid = 0;
    logic [6:0] angle_idx; logic [8:0] distance; logic [7:0] thr_cm = 8'd100;
    logic [10:0] wx, wy; logic we_green, we_red, wdata, busy;
    object_plotter dut (.*);
    always #5 clk = ~clk;

    logic pg, pr;
    fb_ram fbg (.wclk(clk), .rclk(clk), .write_enable(we_green), .wdata(wdata), .wx(wx), .wy(wy), .rx(10'd0), .ry(9'd0), .rdata(pg));
    fb_ram fbr (.wclk(clk), .rclk(clk), .write_enable(we_red),   .wdata(wdata), .wx(wx), .wy(wy), .rx(10'd0), .ry(9'd0), .rdata(pr));

    int errors = 0;
    task check(bit c, string m); if (!c) begin errors++; $display("FAIL: %s", m); end endtask

    function automatic int cnt(input bit red, input int cx, input int cy);   // set pixels in the 3x3 around (cx,cy)
        int n = 0;
        for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
            n += red ? fbr.mem[(cy+j)*640 + cx+i] : fbg.mem[(cy+j)*640 + cx+i];
        return n;
    endfunction
    function automatic int total(input bit red);
        int n = 0;
        for (int k = 0; k < 307200; k++) n += red ? fbr.mem[k] : fbg.mem[k];
        return n;
    endfunction

    task send(input int a, input int d);
        @(posedge clk); angle_idx <= a; distance <= d; sample_valid <= 1;
        @(posedge clk); sample_valid <= 0;
        wait (busy); wait (!busy); repeat (3) @(posedge clk);
    endtask

    initial begin
        for (int k = 0; k < 307200; k++) begin fbg.mem[k] = 0; fbr.mem[k] = 0; end
        repeat (4) @(posedge clk); reset = 0; repeat (2) @(posedge clk);

        // 90 deg (angle_idx 50 -> rom idx 100: straight up), 200 cm, thr 100 -> green. y = 420 - 300*200/256 = 186
        send(50, 200);
        check(cnt(0, 320, 186) == 9, "green dot at (320,186)");
        check(total(0) == 9 && total(1) == 0, "only that one dot");

        // same angle, 50 cm -> red, old green erased. y = 420 - 300*50/256 = 362 (361.4 -> 361 with floor)
        send(50, 50);
        check(total(0) == 0, "old green dot erased");
        check(total(1) == 9, "red dot drawn");
        check(cnt(1, 320, 361) == 9 || cnt(1, 320, 362) == 9, "red dot near (320,361)");

        // same angle, red -> green change at 150 cm (thr 100): old red erased
        send(50, 150);
        check(total(1) == 0 && total(0) == 9, "red->green: red erased, green drawn");

        // no echo (511): dot removed, nothing drawn
        send(50, 511);
        check(total(0) == 0 && total(1) == 0, "no echo erases dot");

        // angle edges: idx 0 (right, 0 deg) and idx 100 (left, 180 deg), 255 cm -> near x=618 / x=22, y=420
        send(0, 255);
        check(cnt(0, 618, 420) == 9, "0 deg edge dot at (618,420)");
        send(100, 255);
        check(total(0) == 18, "two dots on screen");
        // 45 deg: angle_idx 25 -> rom idx 50, 128 cm = half radius: about (320+106, 420-106)
        send(25, 128);
        check(total(0) == 27, "three dots");
        // threshold exactly equal -> red
        send(30, 100);
        check(total(1) == 9, "distance == threshold is red");
        if (errors == 0) $display("ALL TESTS PASSED"); else $display("%0d ERRORS", errors);
        $finish;
    end
    initial begin #50_000_000; $display("TIMEOUT"); $finish; end
endmodule
