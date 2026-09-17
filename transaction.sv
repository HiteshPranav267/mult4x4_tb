// ============================================================
// transaction.sv
// One transaction = one test case: a pair of 4-bit inputs to
// multiply, plus the product once known. This class is the
// "unit of currency" passed between generator -> driver, and
// separately, monitor -> scoreboard.
// ============================================================

class transaction;

    // rand: these fields get filled in by randomize() calls,
    // constrained by the 'constraint' blocks below.
    rand logic [3:0] a;
    rand logic [3:0] b;

    // Not randomized - this gets filled in AFTER the DUT computes
    // it (by the monitor), not before (unlike a and b).
    logic [7:0] product;

    // Constraint: without this, a and b would just be uniformly
    // random across their full 4-bit range (0-15), which is fine
    // by default - but constraints let us deliberately bias
    // toward interesting cases. Here we occasionally force edge
    // values (0 and 15) since random stimulus alone can under-hit
    // extremes like "multiply by zero" or "maximum x maximum".
    constraint edge_case_bias {
        a dist { 0 := 2, 15 := 2, [1:14] :/ 16 };
        b dist { 0 := 2, 15 := 2, [1:14] :/ 16 };
    }

    // Utility method: print a transaction in a readable form,
    // used for debug/log output from the driver, monitor, etc.
    function void display(string tag);
        $display("[%s] a=%0d b=%0d product=%0d", tag, a, b, product);
    endfunction

    // Deep copy - needed because class instances are handles
    // (references), not values. Without this, passing a
    // transaction around risks multiple components pointing at
    // the SAME object and overwriting each other's data.
    function transaction copy();
        transaction t = new();
        t.a = this.a;
        t.b = this.b;
        t.product = this.product;
        return t;
    endfunction

endclass
