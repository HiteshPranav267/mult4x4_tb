// ============================================================
// monitor.sv
// Passively observes the DUT's interface (a, b, product) - never
// drives anything. Packages what it sees into a transaction and
// forwards it to the scoreboard for checking, and separately
// exposes it for coverage sampling.
// ============================================================

class monitor;

    // MONITOR modport: only 'input' direction allowed - the
    // compiler itself prevents this class from accidentally
    // driving a or b, enforcing the passive-observer role.
    virtual mult_if.MONITOR vif;

    mailbox #(transaction) mon2scb_mbox;

    // Direct handle to the coverage collector - not a mailbox, since
    // coverage sampling is a synchronous "record this now" action,
    // not a queued, independently-paced consumer like the scoreboard.
    coverage cov;

    function new(virtual mult_if.MONITOR vif, mailbox #(transaction) mbox, coverage cov);
        this.vif           = vif;
        this.mon2scb_mbox  = mbox;
        this.cov           = cov;
    endfunction

    task run();
        transaction tx;
        forever begin
            @(vif.mon_cb);

            // Since mult4x4 is purely combinational, 'product' is
            // already valid by the time we sample it here (same
            // clock edge the driver just applied a/b on, in this
            // simple no-latency DUT). For a DUT with real internal
            // clocked latency, the monitor would need to account
            // for that delay before sampling the output - worth
            // remembering as a limitation of this specific design.
            tx = new();
            tx.a       = vif.mon_cb.a;
            tx.b       = vif.mon_cb.b;
            tx.product = vif.mon_cb.product;

            mon2scb_mbox.put(tx);
            cov.sample(tx);
            tx.display("MON");
        end
    endtask

endclass
