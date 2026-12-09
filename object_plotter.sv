// USed claude to help convert the distance into coordinates to plot onto the VGA.
// Object plotter: turns one (angle, distance) sample into a 3x3 dot on the radar.
//  - Position: the point on that angle's sweep_rom line (center (320,420), radius 300 px = 256 cm),
//    x = 320 + (x1-320)*d/256,  y = 420 - (420-y1)*d/256.
//  - Colour: red layer if distance <= thr_cm, green layer otherwise. Distance >= 256 (incl. 511 = no echo): no dot.
//  - The previous dot at the same angle is erased first (positions are kept in a small RAM).
// Each layer is a 1-bit framebuffer (fb_ram); this module only produces the write port signals.
module object_plotter (
    input  logic        clk, reset, ready,
    input  logic        sample_valid,
    input  logic [6:0]  angle_idx,       // 0..100 -> sweep_rom index 2*angle_idx (0..200)
    input  logic [8:0]  distance,        // cm
    input  logic [7:0]  thr_cm,          // red if distance <= thr_cm
    output logic [10:0] wx, wy,
    output logic        we_green, we_red,
    output logic        wdata,           // 1 = draw, 0 = erase
    output logic        busy
);
    typedef enum logic [2:0] {P_IDLE, P_CALC, P_WAIT, P_ERASE, P_DRAW} state_t;
    state_t state;

    logic [7:0]  plot_idx;
    logic [8:0]  d_reg;
    logic        new_valid, new_red;
    logic [10:0] new_x, new_y;
    logic [1:0]  cx, cy;
    logic        pix_done;

    logic [10:0] rx1, ry1;
    sweep_rom rom (.idx(plot_idx), .x0(), .y0(), .x1(rx1), .y1(ry1));

    // geometry
    logic signed [11:0] ddx, ddy;
    logic signed [23:0] pdx, pdy, cand_x, cand_y;
    always_comb begin
        ddx    = $signed({1'b0, rx1}) - 12'sd320;
        ddy    = 12'sd420 - $signed({1'b0, ry1});
        pdx    = ddx * $signed({1'b0, d_reg[7:0]});
        pdy    = ddy * $signed({1'b0, d_reg[7:0]});
        cand_x = 24'sd320 + (pdx >>> 8);
        cand_y = 24'sd420 - (pdy >>> 8);
    end

    // last dot position for each angle
    logic [18:0] dotmem [0:127];
    logic [18:0] rd_data;
    logic [127:0] dot_valid;
    logic dm_we;
    assign dm_we = (state == P_DRAW) && pix_done && new_valid;
    always_ff @(posedge clk) begin
        if (dm_we) dotmem[plot_idx[7:1]] <= {new_x[9:0], new_y[8:0]};
        rd_data <= dotmem[plot_idx[7:1]];
    end

    logic        old_valid;
    logic [10:0] old_x, old_y;
    assign old_valid = dot_valid[plot_idx[7:1]];
    assign old_x     = {1'b0, rd_data[18:9]};
    assign old_y     = {2'b0, rd_data[8:0]};

    assign pix_done = (cx == 2'd2) && (cy == 2'd2);

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= P_IDLE;  dot_valid <= '0;  cx <= '0;  cy <= '0;
        end else begin
            case (state)
                P_IDLE: if (ready && sample_valid) begin
                    plot_idx <= {angle_idx, 1'b0};
                    d_reg    <= distance;
                    state    <= P_CALC;
                end
                P_CALC: begin                          // ROM + multiply settle, register the result
                    new_valid <= ~d_reg[8];
                    new_red   <= (d_reg[7:0] <= thr_cm);
                    new_x     <= cand_x[10:0];
                    new_y     <= cand_y[10:0];
                    state     <= P_WAIT;
                end
                P_WAIT: begin cx <= '0; cy <= '0; state <= P_ERASE; end   // dotmem read data is ready now
                P_ERASE, P_DRAW: begin
                    if (pix_done) begin
                        cx <= '0;  cy <= '0;
                        if (state == P_ERASE) state <= P_DRAW;
                        else begin
                            dot_valid[plot_idx[7:1]] <= new_valid;
                            state <= P_IDLE;
                        end
                    end else if (cx == 2'd2) begin cx <= '0; cy <= cy + 2'd1; end
                    else cx <= cx + 2'd1;
                end
                default: state <= P_IDLE;
            endcase
        end
    end

    logic [10:0] bx, by;
    assign bx = (state == P_ERASE) ? old_x : new_x;
    assign by = (state == P_ERASE) ? old_y : new_y;
    assign wx = bx + {9'b0, cx} - 11'd1;
    assign wy = by + {9'b0, cy} - 11'd1;

    assign we_green = ((state == P_ERASE) && old_valid) || ((state == P_DRAW) && new_valid && !new_red);
    assign we_red   = ((state == P_ERASE) && old_valid) || ((state == P_DRAW) && new_valid &&  new_red);
    assign wdata    = (state == P_DRAW);
    assign busy     = (state != P_IDLE);
endmodule // object_plotter
