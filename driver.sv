// ============================================================
// driver.sv
// Pulls transactions out of the generator's mailbox and drives
// them onto the DUT, one per clock edge, through the interface's
// driver clocking block (mult_if.drv_cb).
// ============================================================

class driver;

    // virtual interface: a HANDLE to the real interface instance
    // that lives in the top-level testbench module. Classes can't
    // directly instantiate interfaces themselves (interfaces are
    // module-level constructs) - a virtual interface is how a
    // class reaches out and touches real DUT signals.
    virtual mult_if.DRIVER vif;

    mailbox #(transaction) gen2drv_mbox;

    function new(virtual mult_if.DRIVER vif, mailbox #(transaction) mbox);
        this.vif          = vif;
        this.gen2drv_mbox = mbox;
    endfunction

    task run();
        transaction tx;
        forever begin
            // .get() blocks (waits) until a transaction is available -
            // this is what naturally paces the driver to the
            // generator's output rate.
            gen2drv_mbox.get(tx);

            // Drive through the clocking block, NOT the raw signals
            // directly - this uses the timing discipline the
            // interface's clocking block defined, avoiding race
            // conditions with the DUT's own signal updates.
            @(vif.drv_cb);
            vif.drv_cb.a <= tx.a;
            vif.drv_cb.b <= tx.b;

            tx.display("DRV");
        end
    endtask

endclass
