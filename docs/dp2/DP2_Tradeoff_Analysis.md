# DP2 Architectural Trade-off Analysis

**Team:** Bell Labs (#63)
**Phase:** DP2 (Optimization & PPA)

## 1. Pipeline Insertion Trade-off (Area vs. Performance)

**Objective:** Increase Fmax by splitting the AES combinational logic (SubBytes + MixColumns).
**Implementation:** Inserted a 128-bit `pipe` register bank after `MixColumns` and implemented a 2-cycle FSM phase tracker.

### The STA Discovery
We expected the pipeline to significantly boost the Fmax. However, our post-layout OpenROAD STA revealed a profound architectural truth:
- **Baseline Critical Path:** 3.04 ns (328 MHz)
- **Pipelined Critical Path:** 3.04 ns (328 MHz)

Why did the Fmax not improve? By analyzing the OpenLane `35-rcx_sta.max.rpt`, we discovered that the absolute longest delay path in the chip is **not the AES mathematical core**; it is the **32-bit combinational read multiplexer** (`address` to `data_out`). 

Because we did not pipeline the APB/CPU read interface, the chip's Fmax remains physically bounded at 328 MHz by the I/O multiplexer's wire parasitics and cell delays.

### The Trade-off Conclusion
Pipelining the AES core cost us a ~6% increase in Area (from 12,287 to 13,033 cells) but yielded **zero system-level Fmax improvement**. This is a classic hardware design lesson: *Optimizing a non-critical path wastes Area and Power without delivering Performance benefits.* 

For a 64 MHz system bus, the baseline 328 MHz already provided a massive 5.1x safety factor. Reverting the pipeline for DP3/DP4 to reclaim the area while keeping the clock-gating is strongly advised.

## 2. 2-Cycle Architecture Trade-off (Latency vs. Throughput)

**Objective:** Prevent Verilog data hazards caused by pipelining a single-cycle feedback loop.
**Implementation:** Extended the AES round computation from 1 cycle to 2 cycles (Phase 0: SubBytes/MixColumns, Phase 1: AddRoundKey).

### Impact
- **Encryption Latency:** Increased from ~10 cycles to ~20 cycles.
- **Throughput:** Halved per clock cycle.

### Justification
For the AI-HDL competition, the system bus runs at a fixed 64 MHz. A 20-cycle AES encryption takes exactly **312.5 nanoseconds**. This is still orders of magnitude faster than the software CPU can generate plaintext, write it over the bus, and read the ciphertext back. Therefore, trading encryption latency for cycle safety has **no negative impact on the perceived system throughput**, making it an excellent trade-off for architectural stability.

## 3. MUX Reduction Trade-off (Cell Density vs. Verification Effort)

**Objective:** Reduce the massive MUX density (62.8%) caused by cascaded `if/else` byte-enable logic.
**Implementation:** Flattened the write conditions to strictly handle 32-bit writes (`data_write_n == 2'b10`), mapping the logic directly to standard-cell Clock Enable (CE) pins instead of logic gates.

### Impact
- **Logic Gates:** Massively reduced data routing MUX trees.
- **Verification:** Required updating the testbench and strict enforcement that the CPU cannot perform 8-bit or 16-bit partial writes. 

### Justification
By constraining the CPU to only perform full 32-bit word writes, we allowed Yosys to map the write logic directly to the D-Flip-Flop Clock Enables. This is the optimal physical design strategy for SkyWater 130nm, drastically reducing routing congestion and dynamic switching power at the cost of a minor software constraint.
