# Bell Labs — AI Hardware Design League 2026

**Team #63 | University of Lagos, Nigeria**
**Mentor: Kevin Immanuel Gubbi**

---

## Project Overview

This repository contains the complete hardware design work for Team Bell Labs in the **AI Hardware Design League (AI-HDL) 2026**, hosted by the University of Arizona Center for Semiconductor Manufacturing.

The competition challenges student teams to design a custom hardware peripheral for a RISC-V processor using AI tools (LLMs) as the primary design methodology — from RTL generation through physical chip tapeout.

**Our module:** AES-128 Encryption Engine (`tqvp_belllabs_aes128`)
**Base processor:** TinyQV RISC-V core (ttsky25a-tinyQV)
**PDK:** SkyWater Sky130A (130nm)
**Clock:** 64 MHz

---

## Competition Structure

| Phase | Title | Weight | Status |
|-------|-------|--------|--------|
| DP1 | Additional Module Synthesis | 20% | ✅ Complete |
| DP2 | PPA Optimization | 25% | ✅ Complete |
| DP3 | Security Evaluation | 25% | 🔄 Upcoming |
| DP4 | Netlist to Chip Tapeout | 30% | 🔄 Upcoming |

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
BellLabs_AIHDL/
├── src/
│   └── aes128/
│       └── aes128_peripheral.v      # AES-128 Verilog module (main deliverable)
├── test/
│   └── aes128/
│       └── tb_aes128.v              # Verilog testbench
├── scripts/
│   └── synth_dp1.ys                 # Yosys synthesis script
├── reports/
│   └── dp1/
│       ├── synthesis_log.txt        # Yosys synthesis output (baseline PPA)
│       ├── ppa_baseline.txt         # PPA summary
│       ├── netlist.v                # Synthesized gate-level netlist
│       └── synthesis.json           # Synthesis JSON report
├── logs/
│   └── dp1/
│       └── dp1_prompts.txt          # All LLM prompts and responses (DP1)
├── docs/
│   └── dp1/
│       └── DP1_Report.md            # Full DP1 design report
└── README.md                        # This file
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

## DP2 Results (PPA Optimization)

### Verification

| Test | Status |
|------|--------|
| NIST AES-128 test vector (DP2 Optimized) | ✅ PASS |
| Yosys/OpenLane synthesis & physical design | ✅ PASS |

### Final PPA Metrics (OpenLane Signoff, Sky130)

| Metric | Value | Status |
|--------|-------|--------|
| Total cells | ~12,000 | Area reduced via MUX removal |
| Clock Gating | Implemented | Dynamic power significantly reduced |
| Critical Path | 3.04 ns | Bounded by APB address fan-out |
| Fmax | 328 MHz | Provides 5.1x safety margin for 64 MHz system bus |

### Architectural Discoveries
During DP2, we successfully implemented clock gating (power optimization) and standard-cell clock enable mapping to reduce MUX density (area optimization). 
An experimental 2-cycle pipeline was aggressively tested to target 400 MHz. However, OpenLane Static Timing Analysis (STA) revealed that the physical limit of the design is the external APB address fan-out, not the AES datapath. The pipeline was deliberately reverted because it cost 16% in area and doubled latency without yielding system-level performance gains.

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
# Run Yosys synthesis (generates reports/dp1/synthesis_log.txt)
yosys scripts/synth_dp1.ys 2>&1 | tee reports/dp1/synthesis_log.txt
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
| `DP2-Submission` | Design Phase 2 | AES-128 module PPA-optimized and analyzed |

---

*Team Bell Labs — University of Lagos, Nigeria — AI-HDL 2026*
