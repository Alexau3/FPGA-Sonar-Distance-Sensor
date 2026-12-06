// Hardware test top: continuous servo sweep with a stop switch.
//   KEY[0]  : reset (active-low)
//   SW[0]   : stop. 1 = servo holds its current position, 0 = sweeps back and forth
//   GPIO_0[SERVO_PIN] : servo signal (orange/yellow wire)
//   LEDR[0] = stop, LEDR[1] = PWM, LEDR[9:2] = position bar
module servo_sweep_top #(
    parameter int PERIOD    = 1_000_000,  // 20 ms @ 50 MHz
    parameter int MIN_P     = 25_000,     // 1.0 ms
    parameter int MAX_P     = 120_000,    // 2.0 ms
    parameter int SWEEP_MS  = 2000,       // one-way sweep time
    parameter int SERVO_PIN = 33          // placeholder: check the header map
)(
    input  logic        CLOCK_50,
    input  logic [3:0]  KEY,
    input  logic [9:0]  SW,
    output logic [9:0]  LEDR,
    inout  wire  [35:0] GPIO_0
);
    logic reset, stop, pwm, frame_done;
    logic [19:0] pulse_length;

    assign reset = ~KEY[0];
    assign stop  = SW[0];

    // Gating the frame tick freezes the FSM, so the pulse width holds.
    servo_sweep_FSM #(
        .MIN_PULSE(MIN_P), .MAX_PULSE(MAX_P), .SWEEP_MS(SWEEP_MS)
    ) sweep (
        .clk(CLOCK_50), .reset(reset),
        .period_done(frame_done & ~stop),
        .pulse_length(pulse_length)
    );

    servo_driver #(
        .PERIOD(PERIOD), .MIN_TICKS(MIN_P), .MAX_TICKS(MAX_P),
        .CENTER((MIN_P + MAX_P) / 2)
    ) servo (
        .clk(CLOCK_50), .reset(reset),
        .pulse_tick(pulse_length),
        .PWM_signal(pwm), .frame_done(frame_done)
    );

    genvar g;
    generate
        for (g = 0; g < 36; g++) begin : gpio
            if (g == SERVO_PIN) assign GPIO_0[g] = pwm;
            else                assign GPIO_0[g] = 1'bz;
        end
    endgenerate

    always_comb begin
        LEDR[0] = stop;
        LEDR[1] = pwm;
        for (int i = 0; i < 8; i++)
            LEDR[i+2] = (pulse_length >= MIN_P + (i + 1) * ((MAX_P - MIN_P) / 9));
    end
endmodule
