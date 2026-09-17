// ============================================================
// generator.sv
// Produces a stream of randomized transactions and pushes each
// one into a mailbox, where the driver picks them up and applies
// them to the DUT. Decoupling generation from driving (via the
// mailbox) means the generator never needs to know or care about
// DUT timing - it just produces stimulus as fast as it can, and
// the mailbox naturally handles the driver consuming it at
// whatever pace the DUT/clock actually allows.
// ============================================================

class generator;

    // mailbox #(transaction): a typed queue. The generator PUTs
    // transactions in; the driver GETs them out. This is how two
    // independently-running class "threads" (started via fork/join
    // or separate processes) communicate safely.
    mailbox #(transaction) gen2drv_mbox;

    // How many transactions to generate - set by whatever
    // instantiates this generator (the environment, later).
    int num_transactions;

    // event used to signal "I'm completely done generating" back
    // to whatever is waiting on this generator to finish.
    event done_event;

    function new(mailbox #(transaction) mbox, int num_tx, event done_ev);
        gen2drv_mbox    = mbox;
        num_transactions = num_tx;
        done_event       = done_ev;
    endfunction

    // Directed corner-case values: one representative value per
    // coverage bucket (ZERO, LOW, HIGH, MAX from coverage.sv).
    // Looping all 4x4 combinations GUARANTEES every cross bin gets
    // hit at least once, regardless of random luck - this is what
    // actually closes coverage to 100%, rather than hoping enough
    // random draws happen to land on every corner.
    logic [3:0] rep_vals[4] = '{0, 4, 11, 15};

    // main generation loop - runs as its own thread once started
    // (started via fork ... generator.run(); ... join_none in the
    // environment/top, so it runs concurrently with everything else)
    task run();
        transaction tx;

        // Phase 1: directed - deterministically hit every (a,b)
        // bucket combination once. 4x4 = 16 transactions.
        for (int i = 0; i < 4; i++) begin
            for (int j = 0; j < 4; j++) begin
                tx = new();
                tx.a = rep_vals[i];
                tx.b = rep_vals[j];
                gen2drv_mbox.put(tx);
                tx.display("GEN-DIRECTED");
            end
        end

        // Phase 2: constrained-random - additional broad, biased
        // random stimulus on top of the guaranteed directed cases.
        for (int i = 0; i < num_transactions; i++) begin
            tx = new();
            if (!tx.randomize()) begin
                $error("Randomization failed on transaction %0d", i);
            end
            gen2drv_mbox.put(tx);
            tx.display("GEN-RANDOM");
        end

        -> done_event; // fire the event: generation is complete
    endtask

endclass