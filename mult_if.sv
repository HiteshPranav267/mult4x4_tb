// ============================================================
// mult_if.sv
// Interface bundling the mult4x4 DUT's signals. Both the driver
// and monitor connect to the DUT through this interface, rather
// than each listing out a, b, product individually.
//
// clk is included even though the DUT itself is combinational -
// the testbench still operates on a clock, to control WHEN new
// stimulus is applied and sampled (this is standard practice:
// even combinational DUTs get exercised synchronously).
// ============================================================

interface mult_if (input logic clk);

    logic [3:0] a;
    logic [3:0] b;
    logic [7:0] product;

    // clocking block: defines exactly when the driver DRIVES signals
    // (on the clock edge) vs when the monitor SAMPLES them, avoiding
    // race conditions between testbench and DUT signal updates.
    clocking drv_cb @(posedge clk);
        output a, b;
    endclocking

    clocking mon_cb @(posedge clk);
        input a, b, product;
    endclocking

    modport DRIVER (clocking drv_cb);
    modport MONITOR (clocking mon_cb);

endinterface
