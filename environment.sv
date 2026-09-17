// ============================================================
// environment.sv
// Top-level testbench class: creates all the mailboxes, builds
// generator/driver/monitor/scoreboard/coverage with the right
// handles connecting them, then runs everything concurrently.
//
// This is the "wiring diagram" of the whole testbench, kept
// separate from tb_top.sv (which only deals with the physical
// DUT instance, clock, and interface - not the class-based
// verification components).
// ============================================================

class environment;

    generator  gen;
    driver     drv;
    monitor    mon;
    scoreboard scb;
    coverage   cov;

    mailbox #(transaction) gen2drv_mbox;
    mailbox #(transaction) mon2scb_mbox;

    event gen_done_event;

    virtual mult_if vif; // full interface handle, split into
                          // modport views when passed to driver/monitor

    // Total = 16 directed corner-case transactions (fixed, from
    // generator.sv's rep_vals loop) + num_transactions random ones.
    // Stored so run() can wait for the CORRECT total completion count.
    int num_transactions;
    int total_transactions;

    function new(virtual mult_if vif, int num_transactions);
        this.vif = vif;
        this.num_transactions   = num_transactions;
        this.total_transactions = 16 + num_transactions;

        gen2drv_mbox = new();
        mon2scb_mbox = new();

        cov = new();
        gen = new(gen2drv_mbox, num_transactions, gen_done_event);
        drv = new(vif.DRIVER,   gen2drv_mbox);
        mon = new(vif.MONITOR,  mon2scb_mbox, cov);
        scb = new(mon2scb_mbox);
    endfunction

    // Runs generator, driver, monitor, and scoreboard concurrently.
    // join_none: don't wait on any of these to "finish" - the
    // generator returns almost instantly (mailbox.put() doesn't
    // consume simulation time), and driver/monitor/scoreboard run
    // 'forever' by design, so joining on any of them is meaningless.
    // Real completion is tracked explicitly below instead.
    task run();
        fork
            gen.run();
            drv.run();
            mon.run();
            scb.run();
        join_none

        // Wait until the scoreboard has actually SCORED as many
        // transactions as were generated - not a guessed fixed
        // delay. This correctly accounts for the driver only being
        // able to apply one transaction per clock edge, regardless
        // of how fast the generator produced them.
        wait (scb.pass_count + scb.fail_count == total_transactions);

        scb.report();
        cov.report();
    endtask

endclass