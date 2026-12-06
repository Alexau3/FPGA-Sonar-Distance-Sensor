/*This synchronizer module takes in a button input
and sends the input through 2 dffs. This helps with metastability
and allows the input to settle to a definite state. 
This module was taken from a previous quarters lab
*/
module synch (input logic clock, reset, in, output logic out);

  logic mid;  // output of first FF, could be named anything

  always_ff @(posedge clock)
    if (reset)
      {mid, out} <= 2'b00;
    else
      {mid, out} <= {in, mid};

endmodule  // synch