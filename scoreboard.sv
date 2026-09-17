// ============================================================
// scoreboard.sv
// Receives observed transactions from the monitor, independently
// recomputes the expected product, and compares. Tracks a running
// pass/fail count and reports a final summary.
//
// "Independently" matters: the scoreboard does NOT trust the DUT's
// own output as ground truth - it recomputes a*b itself, in plain
// SystemVerilog arithmetic, as the reference model. This is what
// makes it an actual check, not just a pass-through logger.
// ============================================================

class scoreboard;

    mailbox #(transaction) mon2scb_mbox;

    int pass_count;
    int fail_count;

    function new(mailbox #(transaction) mbox);
        mon2scb_mbox = mbox;
        pass_count   = 0;
        fail_count   = 0;
    endfunction

    task run();
        transaction tx;
        logic [7:0] expected;
        forever begin
            mon2scb_mbox.get(tx);

            // Reference model: plain multiplication, computed
            // completely independently of the DUT's own logic.
            expected = tx.a * tx.b;

            if (tx.product === expected) begin
                pass_count++;
                $display("[SCB] PASS: a=%0d b=%0d product=%0d (expected=%0d)",
                          tx.a, tx.b, tx.product, expected);
            end
            else begin
                fail_count++;
                $error("[SCB] FAIL: a=%0d b=%0d product=%0d (expected=%0d)",
                        tx.a, tx.b, tx.product, expected);
            end
        end
    endtask

    // Called at the end of simulation (from tb_top) to print a
    // final summary - this is the number you'd actually report.
    function void report();
        $display("========================================");
        $display(" SCOREBOARD SUMMARY");
        $display("   PASS: %0d", pass_count);
        $display("   FAIL: %0d", fail_count);
        $display("========================================");
    endfunction

endclass
