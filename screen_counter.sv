module screen_counter (
    input logic start, clk, reset,
    output logic [10:0] x, y,
    output logic active, done
);
    localparam logic [10:0] X_MAX = 11'd639;
    localparam logic [10:0] Y_MAX = 11'd479;

    always_ff @(posedge clk) begin
        done <= 1'b0;
        if (reset) begin  // reset
            x <= 11'd0;
            y <= 11'd0;
            active <= 1'b0;
        end
        else if (!active) begin
            // hold counters at 0 and wait for start
            x <= 11'd0;
            y <= 11'd0;
            if (start) active <= 1'b1;
        end
        else begin
            if (x == X_MAX && y == Y_MAX) begin
                active <= 1'b0;
                done   <= 1'b1;
                x      <= 11'd0;
                y      <= 11'd0;
            end
            else if (x == X_MAX) begin
                x <= 11'd0;
                y <= y + 11'd1;
            end
            else begin
                x <= x + 11'd1;
            end
        end
    end

endmodule  // screen_counter