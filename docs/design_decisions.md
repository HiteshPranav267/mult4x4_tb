# Design Decisions

## Why the DUT is trivial on purpose

A 4-bit combinational multiplier was chosen specifically because its correctness is nearly self-evident (`a*b`), which keeps the reference model in the scoreboard trivially trustworthy and puts all the real engineering weight on the **testbench architecture** - the actual subject of this project. A more complex DUT would risk conflating "is my testbench right?" with "is my DUT right?".

## Why mailboxes for generator->driver and monitor->scoreboard, but a direct call for coverage

Mailboxes decouple two independently-paced processes - the generator can produce transactions far faster than the clock-limited driver can apply them, and the mailbox absorbs that mismatch safely. Coverage sampling has no independent pace to decouple - it's a direct, synchronous observation tied to the same moment the monitor captures a transaction - so a plain method call (`cov.sample(tx)`) was chosen instead of adding a third mailbox purely for architectural symmetry. Using a mailbox there would have been unnecessary complexity with no real benefit.

## Why clocking blocks and modports on the interface

Driving or sampling raw interface signals directly (`vif.a <= value` instead of `vif.drv_cb.a <= value`) is a common source of race conditions in SystemVerilog testbenches - the exact timing relative to the clock edge becomes simulator/tool-dependent rather than explicitly defined. Clocking blocks make this timing explicit and safe. Modports (`DRIVER` vs `MONITOR`) additionally enforce - at compile time - that the driver can only drive and the monitor can only observe, preventing an entire class of accidental-role-reversal bugs before simulation even runs.

## Why constrained-random alone was not sufficient, and directed testing was added

The first working version of this testbench used only constrained-random stimulus (with `dist`-weighted bias toward 0 and 15). Running 50 random transactions produced **91.67% functional coverage**, not 100% - one or more of the 16 (a,b) bucket-cross combinations simply weren't hit by chance, despite the edge-case bias.

**Fix:** added a directed generation phase - a deterministic 4x4 sweep over one representative value per coverage bucket (`0, 4, 11, 15`), guaranteeing every cross-bin is hit regardless of randomization outcome, run before the random phase continues to add broader stimulus on top. This produced **100.00%** coverage, deterministically, on every run.

**Why this is the right lesson, not just the right fix:** constrained-random alone is not a reliable way to reach 100% coverage in general - it's a probabilistic tool, and closing the final gap almost always requires directed, deliberate test cases targeting the specific corners random stimulus is unlikely to reach on its own. This is standard, expected practice in real verification work, not a workaround.

## Bug found and fixed: premature simulation termination (`join_any` + fixed delay)

**The bug:** the original `environment.run()` used `fork ... join_any` (proceed as soon as any forked thread finishes) followed by a fixed `#20` delay, then reported results and ended the simulation. Since `mailbox.put()` does not consume simulation time, the generator's loop completed **all 50 transactions essentially instantly** at time 0, making it the "first thread to finish" and immediately satisfying `join_any` - long before the driver (which can only apply one transaction per clock edge) had processed more than a couple of them. The result: only 2 of 50 transactions were ever actually driven, observed, and scored before `$finish` was called, while reporting a "PASS: 2, FAIL: 0" summary that looked clean but represented almost none of the intended test.

**How it was found:** by reading the actual simulation log line-by-line rather than only checking the final PASS/FAIL numbers - the giveaway was that all `[GEN]` lines appeared before a single `[DRV]` line, and `$finish` fired at only 20ns.

**The fix:** changed to `fork ... join_none` (don't wait on any thread's natural completion at all) followed by an explicit condition: `wait (scb.pass_count + scb.fail_count == total_transactions);` - correctly waiting for every generated transaction to actually be scored, regardless of how many clock cycles that takes.

**Why this is included here rather than hidden:** a clean-looking PASS/FAIL summary that silently represents only a fraction of intended testing is a genuinely dangerous, realistic verification failure mode - the kind of bug that gives false confidence rather than an obvious crash. Recognizing it required actually reading simulation output critically rather than trusting a summary line at face value - a real, transferable verification instinct worth being able to describe explicitly.

## Known limitations (accepted, not fixed)

- The DUT is purely combinational with no internal latency; the monitor's sampling logic includes a comment noting this assumption would need revisiting for a DUT with real clocked internal delay.
- Directed test values (`0, 4, 11, 15`) are hardcoded as one representative per bucket, not derived programmatically from the coverage model itself - acceptable for a fixed, small bucket count, but would not scale cleanly to a much larger or dynamically-defined coverage model.
