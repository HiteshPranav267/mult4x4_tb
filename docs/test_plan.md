# Test Plan

## What was tested

**Functional correctness:** every transaction (66 total: 16 directed + 50 random) was independently checked by the scoreboard against a plain `a*b` reference model. Result: **66 PASS, 0 FAIL**.

**Functional coverage:** tracked via `covergroup mult_cg`, with coverpoints on `a` and `b` (each bucketed into ZERO/LOW/HIGH/MAX) and a `cross` of both. Result: **100.00%** - every one of the 16 cross-bins confirmed hit.

**Verification-infrastructure correctness (a test of the testbench itself, not the DUT):** confirmed that all generated transactions are actually processed before the simulation ends, by checking that `$finish` fires only after `scb.pass_count + scb.fail_count` equals the true total transaction count - this was specifically re-verified after fixing the premature-termination bug (see `design_decisions.md`).

## Why directed + random together, rather than either alone

Random alone (as first attempted) reached 91.67% coverage - a real, measured gap, not a hypothetical one. Directed alone would guarantee coverage of the specific bucket combinations chosen, but would provide no evidence about behavior at values *between* those buckets. Combining both gives deterministic guarantee of the corner cases plus broader confidence from randomized in-between values - the actual, standard justification for combining these two techniques in real verification, rather than treating it as an arbitrary choice.

## What this test plan does NOT cover

- **Only one DUT variant was tested.** There is no intentionally-buggy version of `mult4x4` in this project to prove the scoreboard actually *catches* a wrong result - all evidence so far is 100% passing, which is good, but a testbench that never observes a failure hasn't fully proven it can detect one.
- **No stress/throughput testing.** Transactions are generated at whatever rate the mailbox and clock allow, but no test specifically targets back-to-back transactions with zero gap, or unusually large `num_transactions` values, to check for mailbox overflow or performance degradation.
- **Coverage bucket boundaries were not exhaustively justified.** The LOW=[1:7]/HIGH=[8:14] split is a reasonable even division of the 4-bit range but was not derived from any specific requirement - a real DUT specification might call for different, requirement-driven bucket boundaries.

## What would be added with more time (in priority order)

1. **A deliberately-buggy DUT variant** (e.g., an off-by-one or incorrect bit-width multiplier) run through the same testbench, to demonstrate and document the scoreboard correctly reporting FAIL - direct proof the checking logic works, not just that the DUT happens to be correct.
2. **A stress test** with a much larger `num_transactions` (e.g., 1000+) to confirm the mailbox-based pipeline and completion-wait logic scale correctly without performance issues or synchronization edge cases.
3. **Reasoned, requirement-driven coverage bucket boundaries**, if this were ever applied to a DUT with an actual specification defining meaningful input ranges (rather than an arbitrary even split).
