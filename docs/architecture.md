# Architecture

## Component Hierarchy

```
tb_top (module)
├── mult_if (interface instance)
├── mult4x4 (DUT instance)
└── environment (class)
    ├── generator
    ├── driver     (connects via vif.DRIVER modport)
    ├── monitor    (connects via vif.MONITOR modport)
    ├── scoreboard
    └── coverage
```

`tb_top` is the only place real hardware (the DUT) and the class-based verification world meet. Everything below `environment` is pure SystemVerilog classes - none of it is synthesizable, all of it exists only during simulation.

## Data Flow

```
generator --[mailbox: gen2drv_mbox]--> driver --[interface]--> DUT
                                                                  |
scoreboard <--[mailbox: mon2scb_mbox]-- monitor <--[interface]---+
                                            |
                                            +--> coverage (direct call, not mailboxed)
```

**Why mailboxes between generator/driver and monitor/scoreboard, but a direct call to coverage?** Mailboxes are for producer/consumer pairs running at independent, decoupled paces - the generator can "produce" far faster than the driver can apply transactions (bounded by the clock), so a mailbox lets them run at their own speeds without one blocking the other unnecessarily. Coverage sampling, by contrast, is a synchronous "record this observation now" action tied directly to when the monitor captures a transaction - there's no independent pacing to decouple, so a direct method call (`cov.sample(tx)`) is simpler and equally correct.

## Signal Interface (`mult_if`)

| Signal | Direction | Width | Notes |
|---|---|---|---|
| `clk` | in (to interface) | 1 | Drives both clocking blocks |
| `a` | driven by driver | 4 | Multiplicand |
| `b` | driven by driver | 4 | Multiplier |
| `product` | observed by monitor | 8 | `a * b`, valid combinationally (no DUT-internal clock delay) |

Two clocking blocks (`drv_cb`, `mon_cb`) enforce a clear timing discipline: the driver only ever writes through `drv_cb` (output-only), the monitor only ever reads through `mon_cb` (input-only) - enforced at compile time via the `DRIVER`/`MONITOR` modports, preventing either component from accidentally taking on the other's role.

## Generation Strategy

Two phases, both flowing through the same pipeline:

1. **Directed phase (16 transactions):** every combination of 4 representative values (`0, 4, 11, 15` - one per coverage bucket: ZERO/LOW/HIGH/MAX) is applied deterministically. This guarantees all 16 functional coverage cross-bins are hit, independent of random chance.
2. **Random phase (N transactions, configurable in `tb_top.sv`):** constrained-random stimulus via `transaction`'s `dist` constraint, biased toward edge values (0, 15) but covering the full input range. This adds broader confidence beyond the fixed directed set.

## Synchronization

The environment's `run()` task forks all four components (`gen`, `drv`, `mon`, `scb`) concurrently with `join_none`, then explicitly waits: `wait (scb.pass_count + scb.fail_count == total_transactions);` before reporting final results and ending simulation. This ensures every generated transaction has actually been driven, observed, and scored before the testbench declares itself finished - critical, since mailbox-based producer/consumer pipelines do not inherently guarantee this without an explicit completion check (see `design_decisions.md` for the specific bug this was built to fix).
