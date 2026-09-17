// ============================================================
// mult4x4.sv
// Simple 4-bit x 4-bit combinational multiplier.
// No clock - pure combinational logic. product = a * b,
// output is 8 bits wide since 4-bit x 4-bit can produce
// values up to 15*15 = 225, which needs 8 bits to represent.
// ============================================================

module mult4x4 (
    input  logic [3:0] a,
    input  logic [3:0] b,
    output logic [7:0] product
);

    assign product = a * b;

endmodule
