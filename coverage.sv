// ============================================================
// coverage.sv
// Functional coverage: tracks WHICH (a,b) combinations were
// actually exercised during simulation, not just how many
// transactions ran. This is what lets you claim "100% coverage"
// with actual evidence, rather than just "we ran N tests."
// ============================================================

class coverage;

    // Local copies the covergroup samples FROM. A covergroup can't
    // sample class-external variables directly in all tool flows,
    // so these act as the "current values" the covergroup reads
    // each time .sample() is called.
    logic [3:0] a_val;
    logic [3:0] b_val;

    // covergroup: declares WHAT to measure, not how - the simulator
    // does the bookkeeping of which bins got hit.
    covergroup mult_cg;

        // coverpoint: tracks the distribution of a single variable.
        // bins split the 4-bit range into meaningful buckets rather
        // than tracking all 16 individual values as equally
        // important - ZERO and MAX are called out specifically
        // since they're the classic edge cases worth confirming
        // were tested, not just implied by a MID range being hit.
        cp_a: coverpoint a_val {
            bins ZERO = {0};
            bins LOW  = {[1:7]};
            bins HIGH = {[8:14]};
            bins MAX  = {15};
        }

        cp_b: coverpoint b_val {
            bins ZERO = {0};
            bins LOW  = {[1:7]};
            bins HIGH = {[8:14]};
            bins MAX  = {15};
        }

        // cross: tracks combinations of BOTH coverpoints together.
        // Hitting ZERO for 'a' and MAX for 'b' separately doesn't
        // prove they were ever tested TOGETHER (e.g. 0 * 15) - the
        // cross is what actually proves that.
        cross_ab: cross cp_a, cp_b;

    endgroup

    function new();
        mult_cg = new();
    endfunction

    // Called once per observed transaction (from the monitor) to
    // record it against the coverage model.
    function void sample(transaction tx);
        a_val = tx.a;
        b_val = tx.b;
        mult_cg.sample();
    endfunction

    // Reports the final coverage percentage - this is the number
    // you'd actually quote ("achieved 100% coverage").
    function void report();
        $display("========================================");
        $display(" FUNCTIONAL COVERAGE: %.2f%%", mult_cg.get_coverage());
        $display("========================================");
    endfunction

endclass
