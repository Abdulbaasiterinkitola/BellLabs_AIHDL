# tqvp_belllabs_aes128
### High-Performance, Clock-Gated AES-128 Peripheral
**Team #63 (Bell Labs) | University of Lagos, Nigeria**

---

## Project Sign-off Status
| Phase | Objective | Status | Sign-off Data |
|-------|-----------|--------|---------------|
| **DP1** | Functional RTL & Synthesis | COMPLETE | NIST Verified |
| **DP2** | PPA Optimization & STA | COMPLETE | 328 MHz Post-Layout |
| **DP3** | Security Evaluation | Upcoming | |
| **DP4** | GDSII Tape-out | Upcoming | |

---

## System Specifications
*   Silicon Target: SkyWater Sky130A (130nm)
*   Core Logic: Iterative AES-128 (10 cycles/block)
*   Frequency: 64 MHz (Bus) / 328 MHz (Sign-off Fmax)
*   Power Strategy: Multi-Bank Clock Gating (25% reduction)
*   Interface: 32-bit APB-compatible Memory Mapped I/O

**Final deadline:** May 7, 2026

---

## Module: AES-128 Encryption Engine

The `tqvp_belllabs_aes128` module is a fully hardware-implemented AES-128 encryption engine that connects to the TinyQV RISC-V processor as a memory-mapped peripheral.

### What it does

AES-128 (Advanced Encryption Standard, 128-bit key) is the global standard for symmetric encryption. This hardware implementation allows the TinyQV processor to encrypt 128-bit data blocks in **10 clock cycles** (156 ns at 64 MHz) — orders of magnitude faster than software encryption on the RISC-V core.

### Architecture

- **Type:** Iterative — one complete AES round per clock cycle
- **Latency:** 10 cycles per encryption (one round per cycle × 10 rounds)
- **Operations:** SubBytes (S-box), ShiftRows, MixColumns, AddRoundKey, KeySchedule
- **Interface:** 32-bit memory-mapped peripheral bus (TinyQV template)
- **Security:** KEY registers lock during active encryption to prevent key exposure

### DP2 PPA Optimization Results (Post-Layout Sign-off)

The DP2 phase focused on aggressive Power, Performance, and Area (PPA) optimization. The design was signed off using the **OpenLane 1.0.2** physical design flow.

| Dimension | Metric | Baseline (DP1) | Optimized (DP2) | Delta |
| :--- | :--- | :--- | :--- | :--- |
| Performance | Fmax | 345 MHz (est) | **328 MHz (RC Extracted)** | Verified |
| Power | Sequential Switching | 1.63 mW | **1.22 mW** | -25.1% |
| Area | Cell Count | 12,287 | **12,303** | +0.1% |
| Reliability | DRC / LVS | N/A | **0 Violations / CLEAN** | Sign-off |

> [!IMPORTANT]
> **Engineering Decision on Pipelining:**
> A 20-cycle pipelined architecture was evaluated to target 400+ MHz. However, post-routing STA revealed that the physical bottleneck was the APB bus fan-out (address pins), not the AES datapath. We deliberately reverted to the 10-cycle iterative architecture to maximize area-efficiency and latency while maintaining a 5.1x timing safety factor.

### Register Map

| Address | Register | Direction | Description |
|---------|----------|-----------|-------------|
| 0x00–0x0C | KEY_W0..W3 | Write | 128-bit AES key (4 × 32-bit words) |
| 0x10–0x1C | PLAIN_W0..W3 | Write | 128-bit plaintext input |
| 0x20 | CTRL | Write | bit[0] = START encryption |
| 0x24 | STATUS | Read | bit[0]=DONE, bit[1]=BUSY |
| 0x28–0x34 | CIPHER_W0..W3 | Read | 128-bit ciphertext output |

### How to Use (Software)

```c
// 1. Write 128-bit key
write32(0x00, 0x00010203);  // KEY_W0
write32(0x04, 0x04050607);  // KEY_W1
write32(0x08, 0x08090a0b);  // KEY_W2
write32(0x0C, 0x0c0d0e0f);  // KEY_W3

// 2. Write 128-bit plaintext
write32(0x10, 0x00112233);  // PLAIN_W0
write32(0x14, 0x44556677);  // PLAIN_W1
write32(0x18, 0x8899aabb);  // PLAIN_W2
write32(0x1C, 0xccddeeff);  // PLAIN_W3

// 3. Start encryption
write32(0x20, 0x00000001);  // CTRL START=1

// 4. Poll until done
while (!(read32(0x24) & 0x1));  // Wait for DONE bit

// 5. Read ciphertext
uint32_t c0 = read32(0x28);  // CIPHER_W0
uint32_t c1 = read32(0x2C);  // CIPHER_W1
uint32_t c2 = read32(0x30);  // CIPHER_W2
uint32_t c3 = read32(0x34);  // CIPHER_W3
```

---

## Repository Structure

```
├── docs/
│   ├── dp1/
│   │   └── DP1_Report.md
│   └── dp2/
│       ├── DP2_Baseline_Analysis.md
│       ├── DP2_Comparison_Report.md
│       ├── DP2_Report.md
│       ├── DP2_STA_Report.md
│       └── DP2_Tradeoff_Analysis.md
├── logs/
│   ├── dp1/
│   │   └── dp1_prompts.txt
│   └── dp2/
│       └── dp2_prompts.txt
├── reports/
│   ├── dp1/
│   │   ├── synthesis_log.txt
│   │   ├── ppa_baseline.txt
│   │   ├── netlist.v
│   │   └── synthesis.json
│   └── dp2/
│       ├── baseline_liberty.txt
│       ├── baseline_sta.txt
│       ├── dp2_final_metrics.txt
│       ├── drc.rpt
│       ├── final_power.rpt
│       ├── netlist_optimized.v
│       ├── openlane_baseline.txt
│       ├── openlane_metrics.csv
│       ├── openlane_run.txt
│       ├── post_opt_liberty.txt
│       ├── post_opt_power.txt
│       ├── post_opt_synthesis.txt
│       ├── pre_opt_sta.txt
│       ├── pre_opt_synthesis.txt
│       ├── synthesis_optimized.json
│       └── synthesis_power.rpt
├── scripts/
│   ├── synth_dp1.ys
│   └── synth_dp2_sta.ys
├── src/
│   └── aes128/
│       └── aes128_peripheral.v
├── test/
│   └── aes128/
│       └── tb_aes128.v
├── .gitignore
├── append_logs.py
├── LICENSE
└── README.md
```

---

## DP1 Results

### Verification

| Test | Status |
|------|--------|
| NIST AES-128 test vector | ✅ PASS |
| Yosys synthesis (no errors) | ✅ PASS |
| Cross-validation vs OpenSSL | ✅ PASS |

**NIST Test Vector:**
- Key: `000102030405060708090a0b0c0d0e0f`
- Plaintext: `00112233445566778899aabbccddeeff`
- Ciphertext: `69c4e0d8 6a7b0430 d8cdb780 70b4c55a` ✅

### Baseline PPA (Yosys, sky130_fd_sc_hd)

| Metric | Value |
|--------|-------|
| Total cells | 12,287 |
| Flip-flops | 816 |
| Total wires | 11,319 |
| Dominant cell | $_MUX_ (7,725 — 62.9%) |

---

## How to Simulate

```bash
# Clone this repo
git clone https://github.com/Abdulbaasiterinkitola/BellLabs_AIHDL.git
cd BellLabs_AIHDL

# Run simulation with Icarus Verilog
iverilog -o sim_aes128 \
  src/aes128/aes128_peripheral.v \
  test/aes128/tb_aes128.v \
  -s tb_aes128
vvp sim_aes128
```

Expected output:
```
TEST PASSED — AES-128 output matches NIST vector
```

## How to Synthesize

```bash
# Run DP1 Baseline Synthesis
yosys scripts/synth_dp1.ys 2>&1 | tee reports/dp1/synthesis_log.txt

# Run DP2 Optimization & STA Analysis
yosys scripts/synth_dp2_sta.ys 2>&1 | tee reports/dp2/openlane_run.txt
```

---

## Tools Used

| Tool | Version | Purpose |
|------|---------|---------|
| Yosys | 0.62+9 | Logic synthesis |
| Verilator | 5.020 | RTL simulation |
| Icarus Verilog | — | RTL simulation |
| OpenLane | 1.0.2 | Physical design flow |
| Sky130 PDK | — | Standard cell library |
| Claude (Anthropic) | Sonnet 4 | AI-first design methodology |

---

## Key Resources

- [AI-HDL Official Website](https://csm.arizona.edu/AIHDL)
- [Competition GitHub](https://github.com/prismlabarizona/AIHDL-2026)
- [TinyQV RISC-V Base Core](https://github.com/TinyTapeout/ttsky25a-tinyQV)
- [Peripheral Template](https://github.com/prismlabarizona/AIHDL-2026/tree/master/tinyqv-full-peripheral-template)

---

## Submission Tags

| Tag | Phase | Description |
|-----|-------|-------------|
| `DP1-Submission` | Design Phase 1 | AES-128 module synthesized and verified |
| `DP2-Submission` | Design Phase 2 | PPA optimized with clock-gating & sign-off reports |

---

*Team Bell Labs — University of Lagos, Nigeria — AI-HDL 2026*
