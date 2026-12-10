`timescale 1ns/1ps
// This is a test becjnh for the screen counter.
// It counts ensure that it countes through all of the pixels in the VGA screen
// Checks for expected x and y for each pixel.
module screen_counter_tb;
  logic clk = 0, reset = 1, start = 0;
  logic [10:0] x, y;
  logic active, done;

  screen_counter dut (.*);

  always #10 clk = ~clk;// 50 MHz

  int pixels;
  logic [10:0] exp_x, exp_y;

  initial begin
    // reset (0,0)
    repeat (3) @(posedge clk);
    reset = 0;
    @(posedge clk); #1;
    if (active || x != 0 || y != 0) begin $display("FAIL: not idle after reset"); end

    // idle x,y must stay at 0 until start is pulsed
    repeat (5) @(posedge clk); #1;
    if (active || x != 0 || y != 0) begin $display("FAIL: moved without start");  end

    // pulse start for one clock
    start = 1; @(posedge clk); #1; start = 0;
    if (!active) begin $display("FAIL: active did not go high");  end

    // scan every pixel: x must run 0-639 for each y 0- 479
    pixels = 0; exp_x = 0; exp_y = 0;
    while (active) begin
      if (x != exp_x || y != exp_y) begin
        $display("FAIL: pixel %0d expected (%0d,%0d) got (%0d,%0d)", pixels, exp_x, exp_y, x, y);
        
      end
      pixels++;
      if (exp_x == 639) begin exp_x = 0; exp_y++; end else exp_x++;
      @(posedge clk); #1;
    end

    // after the last pixel: done pulses for one clock, counters back to 0
    if (!done) begin $display("FAIL: done did not pulse");  end
    if (pixels != 640*480) begin $display("FAIL: visited %0d pixels, expected %0d", pixels, 640*480);  end
    @(posedge clk); #1;
    if (done) begin $display("FAIL: done lasted more than one clock");  end
    if (x != 0 || y != 0) begin $display("FAIL: counters not back at 0");  end

    if (errors == 0) $display("PASS: %0d pixels scanned in order, done pulsed once", pixels);
    else             $display("%0d error(s)", errors);
    $stop;
  end
endmodule
