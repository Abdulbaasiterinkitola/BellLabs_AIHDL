# DP2 Comparison Report: Baseline vs. Optimized

**Team:** Bell Labs (#63)
**Phase:** DP2 (Optimization & PPA)

This report details the final Power, Performance, and Area (PPA) metrics extracted from the OpenLane sign-off flow, comparing the initial DP1 baseline against the final DP2 pipelined architecture.

## 1. PPA Metrics Comparison

| Metric | DP1 Baseline | DP2 Optimized (400MHz Target) | Delta |
| :--- | :--- | :--- | :--- |
| **Total Cell Count** | ~12,287 | 14,262 | +16.0% (Area Penalty) |
| **Internal Critical Path** | 3.04 ns (328 MHz) | 7.58 ns (131 MHz) | +149% (Massive Regression) |
| **Encryption Latency** | ~10 cycles | ~20 cycles | +100% (Lower Throughput) |
| **Setup/Hold Violations** | None | **Hold Violations (Failed)** | Flow Failed |
| **Max Fanout/Slew** | Present | Violations Present | Unresolved |
| **Clock Gating Implemented** | No | Yes | Improved Dynamic Power |
| **Pipeline Implemented** | No | Yes (2-cycle AES) | Implemented |

## 2. Trade-Off Analysis & The 400 MHz Failure

### The Optimization Objective Was Not Met
The explicit goal of DP2 was to push the $F_{max}$ to ~400 MHz by pipelining the AES computational core (`MixColumns`) and flattening the read multiplexer. **We entirely failed to meet this requirement.** Instead of improving performance, the DP2 architectural changes triggered a catastrophic timing regression, dropping the theoretical $F_{max}$ from 328 MHz down to 131 MHz.

### Root Cause: The APB Interface Bottleneck
The post-layout STA from the 400 MHz (2.5 ns) constrained run conclusively proves that the AES mathematical core is **not** the bottleneck. 

The critical path (7.58 ns) originates entirely from the `address` input pins. In the DP2 architecture, the 6-bit `address` must combinationally drive:
1. The one-hot decoder for the read-path multiplexer (Option B).
2. The massive clock-enable trees for the `KEY` and `PLAINTEXT` 32-bit register banks.

When we forced the OpenLane synthesis engine (Yosys/OpenROAD) to target 2.5 ns, it panicked trying to fix the immense fan-out on these `address` lines. It inserted massive, highly-skewed buffer trees, causing extreme slew and fan-out violations. In its desperate attempt to fix setup timing on the heavily loaded address nets, it introduced severe **Hold Violations** across the clock tree, causing the entire physical design flow to fail.

### Area and Latency Costs
The addition of the 128-bit pipeline register bank (`pipe_c0-c3`) and the explicit `ST_PIPE` state logic successfully split the AES datapath, but this came at a direct cost:
1. **Area:** The cell count increased from ~12k to over 14,260 cells.
2. **Latency:** The encryption latency doubled to 20 cycles.

Because the datapath was never the physical bottleneck, pipelining it wasted Area (+16%) and Latency without yielding a single megahertz of system-level performance.

## 3. Next Steps (DP3 Recommendations)
The DP2 optimizations revealed a profound architectural truth: **You cannot reach 400 MHz on Sky130 without pipelining the APB/CPU I/O interface itself.** 

To fix this in DP3:
1. **Rollback the AES Pipeline:** Revert the 128-bit pipeline register and the `ST_PIPE` FSM state. It costs area and latency for zero benefit.
2. **Pipeline the Address Bus:** Register the incoming `address` and control signals *before* they hit the decoders, isolating the external APB bus delay from the internal fan-out trees.
