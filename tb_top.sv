// ============================================================
// tb_top.sv
// Top-level testbench module. This is the ONLY place actual
// hardware (the DUT) and the class-based verification world
// meet: it instantiates the real interface and DUT, generates
// the clock, then hands a virtual interface handle to the
// environment class to drive everything else.
//
// This is the module you set as the simulation TOP in Vivado.
// ============================================================

`timescale 1ns / 1ps

module tb_top;

    logic clk;

    // Real interface instance - this is what vif (virtual
    // interface) handles inside the classes actually point to.
    mult_if intf (.clk(clk));

    // DUT instantiation - wired directly to the interface's
    // signals. Since mult4x4 is combinational, no clock port
    // is needed on the DUT itself.
    mult4x4 dut (
        .a       (intf.a),
        .b       (intf.b),
        .product (intf.product)
    );

    // Clock generation - 10ns period (100MHz), same convention
    // as the AES project's testbench.
    always #5 clk = ~clk;

    environment env;

    initial begin
        clk = 1'b0;

        // Build the environment, telling it to run 50 randomized
        // transactions. This number is deliberately chosen to be
        // large enough that the coverage cross (4 x 4 = 16 bins)
        // has a realistic chance of being fully hit through random
        // stimulus alone, given the edge-case bias in transaction.sv.
        env = new(intf, 50);

        env.run();

        $display("Testbench complete.");
        $finish;
    end

endmodule
