/* This module is the sensor driver for the ultrasonic sensor.
inputs:  -clk boards clock CLOCK_50
		   -reset resets the state back to idle
		   -start control signal to start the sensor
		   -echo  the signal from the sensor indicating that it has hit an object
			
outputs: -trig signal sent to sensor to start the sound wave
			-done signal indicating that it has finished measuring the distance
			-distance the distance from sensor to object

*/
module sensor_driver #(
    parameter TRIG_CYCLES  = 500,
    parameter CM_CYCLES    = 2900,
    parameter MAX_CM       = 400,
    parameter WAIT_TIMEOUT = 250_000         // 5 ms
)(
    input  logic       clk, reset, start, echo,
    output logic       trig, done,
    output logic [8:0] distance          // 511 = no echo
);
    typedef enum logic [1:0] {IDLE, TRIG, WAIT, MEASURE} state_t;
    state_t      state;
    logic [20:0] count;// reusable counter used to compate with trig cycle, cm cycle, and wait timeout
    logic [8:0]  cm; // distance to object
    logic        echo_meta, echo_sync; // synch logic

    // two-flip-flop synchronizer
    always_ff @(posedge clk) begin
        echo_meta <= echo;
        echo_sync <= echo_meta;
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;  count <= '0;  cm <= '0;
            done  <= 1'b0;  distance <= '1;
        end else begin
            done <= 1'b0;                // done lasts one cycle
            case (state)
                IDLE: if (start) begin // wait for start signal
                    count <= '0;
                    state <= TRIG;
                end

                TRIG: if (count == TRIG_CYCLES - 1) begin // sends a trigger to start the wave every 10us
                    count <= '0;
                    state <= WAIT;
                end else count <= count + 1'b1;

                WAIT: if (echo_sync) begin // when echo returns go to measure state
                    count <= '0;
                    cm    <= '0;
                    state <= MEASURE;
                end else if (count == WAIT_TIMEOUT - 1) begin // if echo has not returned go back to idle state
                    distance <= '1;
                    done     <= 1'b1;
                    state    <= IDLE;
                end else count <= count + 1'b1;
						// once echo falls go back to idle state and send done signal
                MEASURE: if (!echo_sync) begin // once echo 
                    distance <= cm;
                    done     <= 1'b1;
                    state    <= IDLE;
						  //2cm / 0.0343 cm/us = 58.3us time for 1 cm distance from sensor
                end else if (count == CM_CYCLES - 1) begin // 58 us x 50mhz = 2900 cycles for each cm
                    count <= '0;
                    if (cm == MAX_CM) begin   // out of range of the sensor
                        distance <= '1;
                        done     <= 1'b1;
                        state    <= IDLE;
                    end else cm <= cm + 1'b1;
                end else count <= count + 1'b1;
            endcase
        end
    end

    assign trig = (state == TRIG); // moore output for trig
endmodule// sensor_driver
