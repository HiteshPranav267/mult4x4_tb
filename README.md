# Layered SystemVerilog Testbench for a 4-bit Multiplier

A reusable, layered verification environment in SystemVerilog (generator, driver, monitor, scoreboard, functional coverage), built around a simple 4-bit x 4-bit combinational multiplier DUT, verified and simulated in AMD Vivado.

The DUT is intentionally trivial - the point of this project is the **verification architecture itself**: separating stimulus generation, signal driving, output observation, and correctness checking into independent, reusable, concurrently-running components, with constrained-random stimulus supplemented by directed corner-case tests to achieve **100% functional coverage**.

## What this demonstrates

- **Layered testbench architecture** - generator, driver, monitor, scoreboard, and coverage as independent SystemVerilog classes, communicating via mailboxes rather than one monolithic test sequence
- **Constrained-random stimulus** - `dist`-weighted randomization biased toward edge-case inputs (0, 15), not just uniform randomness
- **Directed corner-case testing** - a deterministic 4x4 sweep of representative bucket values, guaranteeing every functional coverage cross-bin is hit regardless of random luck
- **Functional coverage** - `covergroup`/`coverpoint`/`cross` tracking exactly which (a,b) input combinations were exercised, reaching 100% coverage with evidence, not assumption
- **Self-checking verification** - an independent reference model (plain `a*b`) in the scoreboard, not trust in the DUT's own output
- **Real concurrency** - generator/driver/monitor/scoreboard run as independent, communicating threads (`fork`/`join_none` + mailboxes), not a single linear `initial` block

## Architecture

```
src/
    mult4x4.sv         - DUT: 4-bit x 4-bit combinational multiplier
tb/
    mult_if.sv          - Interface bundling DUT signals, with driver/monitor clocking blocks and modports
    transaction.sv       - Transaction class: one (a,b) stimulus unit, with constrained randomization
    generator.sv          - Produces directed corner-case transactions, then constrained-random ones
    driver.sv              - Drives transactions onto the DUT via the interface
    monitor.sv               - Passively observes DUT inputs/outputs, forwards to scoreboard + coverage
    scoreboard.sv              - Independently recomputes expected product, compares, tracks pass/fail
    coverage.sv                 - Functional coverage: coverpoints on a, b, and their cross
    environment.sv                - Instantiates and connects everything, runs it all concurrently
    tb_top.sv                      - Top-level module: real DUT + interface instance, clock, kicks off environment
docs/
    architecture.md
    design_decisions.md
    test_plan.md
```

## Results

**Functional verification:** 66 total transactions (16 directed corner-case + 50 constrained-random), **66 PASS, 0 FAIL**.

**Functional coverage:** **100.00%**, achieved via directed testing of all 16 (a,b) bucket-cross combinations, supplemented by constrained-random stimulus for broader confidence.

## How to reproduce this in Vivado

1. Create a new RTL Project (any target part - simulation only, no board required)
2. Add `src/mult4x4.sv` as a design source
3. Add every file in `tb/` (`mult_if.sv`, `transaction.sv`, `generator.sv`, `driver.sv`, `monitor.sv`, `scoreboard.sv`, `coverage.sv`, `environment.sv`, `tb_top.sv`) as simulation sources
4. Set `tb_top` as the simulation top
5. Run Behavioral Simulation
6. Check the Tcl console for the PASS/FAIL summary and the final coverage percentage
