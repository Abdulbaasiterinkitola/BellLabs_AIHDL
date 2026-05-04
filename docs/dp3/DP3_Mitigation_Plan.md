# DP3 Mitigation Plan — tqvp_belllabs_aes128

**Team Bell Labs (#63) | University of Lagos, Nigeria**

---

## 1. Top 3 Priority Threats Selected for Mitigation
1. **Key Register Readback (Score: 50):** The most critical flaw. Allows any software to steal the key instantly.
2. **Bus Snooping / Tampering (Score: 39):** Allows data corruption midway through encryption, which could be used for Differential Fault Analysis.
3. **Information Residue (Score: 32):** Old ciphertext remains in registers, potentially leaking data across different user sessions.

## 2. Countermeasure Implementation Details

### Countermeasure 1: Write-Only Key Registers (CWE-1271)
- **Description:** Hardens the memory-mapped interface to prevent key extraction.
- **Threat Addressed:** Key Register Readback (DREAD: 50).
- **Verilog Approach:** Modified the read multiplexer in the `always @(*)` block to return `32'h0` for addresses `0x00` through `0x0C`.
- **Proof of Concept:** A read operation to the key addresses must return all zeros in simulation.
- **PPA Overhead:** **Negligible.** Removes existing MUX paths; potentially reduces area slightly.

### Countermeasure 2: Input Register Locking (CWE-1301)
- **Description:** Prevents overwriting of key or plaintext during active encryption cycles.
- **Threat Addressed:** Bus Tampering (DREAD: 39).
- **Verilog Approach:** Updated `key_wr_en` and `plain_wr_en` signals to include a `fsm != ST_ENC` condition.
- **Proof of Concept:** Attempting to write to `0x10` while `STATUS[1]` (Busy) is high must leave the register value unchanged.
- **PPA Overhead:** **Minimal.** Adds two 2-input AND gates to the write-enable logic.

### Countermeasure 3: Start-of-Encryption Sanitization (CWE-226)
- **Description:** Clears the result registers (Ciphertext) at the start of a new operation.
- **Threat Addressed:** Information Residue (DREAD: 32).
- **Verilog Approach:** Added synchronous clear logic to `cipher_w0..3` inside the `6'h20` (START) address check.
- **Proof of Concept:** Verify that `CIPHER_W` registers are `0` immediately after the `START` bit is toggled.
- **PPA Overhead:** **Minimal.** Adds reset-priority logic to the ciphertext register bank.

## 3. Implementation Timeline
| Task | Priority | Status |
| :--- | :--- | :--- |
| **Vulnerability Assessment** | 1 | Completed |
| **Write-Only Hardening** | 2 | Implemented |
| **Bus Tamper Locking** | 3 | Implemented |
| **Residue Sanitization** | 4 | Implemented |
| **Validation (Proof of Security)** | 5 | Scheduled (Next Step) |

## 4. Unmitigated Risks
**Power Side-Channel Analysis (DPA):**
- **Justification:** Mitigation requires complex architectural changes such as "Masking" (splitting variables into random shares) or "Dual-Rail Precharge Logic." These would increase the area and power consumption by 2x-3x, violating the core DP2 optimization goals.
- **Risk Acceptance:** High. We accept this risk as the design is intended for low-power embedded systems where physical access is restricted.

---
*Team Bell Labs | DP3 Mitigation Strategy*
