module DE1_SoC (
    //////////// CLOCK //////////
    input               CLOCK_50,
    input               CLOCK2_50,
    input               CLOCK3_50,
    input               CLOCK4_50,

    //////////// KEY (Active-Low Pushbuttons) //////////
    input       [3:0]   KEY,

    //////////// SW (Slide Switches) //////////
    input       [9:0]   SW,

    //////////// LEDR (Red LEDs) //////////
    output      [9:0]   LEDR,

    //////////// HEX (Active-Low 7-Segment Displays) //////////
    output      [6:0]   HEX0,
    output      [6:0]   HEX1,
    output      [6:0]   HEX2,
    output      [6:0]   HEX3,
    output      [6:0]   HEX4,
    output      [6:0]   HEX5
);

    // Example: Connect switches directly to red LEDs
    assign LEDR = SW;

    // Default: Turn off unused 7-segment displays (active-low)
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;

endmodule
