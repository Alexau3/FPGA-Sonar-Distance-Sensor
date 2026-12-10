// This is the sensor driver tb, it replicates a trigger being emmited and echo being captured after a certain amount of time
// This replicates the distance detection of the sensor, sending out a wave and waiting for the wave to bounce back.
module sensor_driver_tb;
    logic clk = 0, reset = 1, start = 0, echo = 0;
    logic trig, done;
    logic [8:0] distance;

    sensor_driver #(.TRIG_CYCLES(5), .CM_CYCLES(10),
                    .MAX_CM(40), .WAIT_TIMEOUT(100))
        dut (.*);

    always #5 clk = ~clk;
	
	
	// Had claude create a task that takes in a int value replicating a echo being
	// returned to the sensor
    // echo_cm < 0 means the sensor never answers
	task automatic ping(input int echo_cm);
		 @(posedge clk); start <= 1;
		 @(posedge clk); start <= 0;
		 wait (trig); wait (!trig);
		 fork
			  begin   // drive the echo
					if (echo_cm >= 0) begin
						 repeat (8) @(posedge clk);
						 echo <= 1;
						 repeat (echo_cm * 10 + 5) @(posedge clk);
						 echo <= 0;
					end
			  end
			  begin   // catch the result whenever it comes
					wait (done);
					$display("echo_cm=%0d -> distance=%0d", echo_cm, distance);
			  end
		 join
		 repeat (5) @(posedge clk);
	endtask
	
   initial begin
		repeat (3) @(posedge clk);
		reset = 0;
		ping(25);// expect 25
		ping(-1);// expect 511 timeout
		ping(50);// expect 511 beyond MAX_CM
		$stop;
	end
endmodule // sensor_driver_tb
