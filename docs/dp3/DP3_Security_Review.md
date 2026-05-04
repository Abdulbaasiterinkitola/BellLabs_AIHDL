# DP3 Security Review Document — tqvp_belllabs_aes128

**Team Bell Labs (#63) | University of Lagos, Nigeria**
**Phase: Security Evaluation and Threat Mitigation**

---

## 1. CIA Triad Analysis

| Pillar | Specific Threat | Attack Scenario | Impact |
| :--- | :--- | :--- | :--- |
| **Confidentiality** | Key Extraction | Malicious software reads `0x00-0C` to retrieve the secret key. | **Critical** |
| **Integrity** | Plaintext Tampering | Attacker overwrites `PLAIN_W` registers while `BUSY` is high. | **High** |
| **Availability** | FSM Denial of Service | Rapid toggling of `START` or `RESET` to block legitimate use. | **Medium** |

---

## 2. STRIDE Threat Model

| Category | Attack Scenario | Feasibility |
| :--- | :--- | :--- |
| **Spoofing** | N/A (Simple bus peripheral). | Low |
| **Tampering** | Modifying Key/Plaintext during active encryption rounds. | **High** |
| **Repudiation** | N/A (No logging). | Low |
| **Information Disclosure** | Memory-mapped extraction of the 128-bit key. | **High** |
| **Denial of Service** | Flooding the CPU with interrupts via continuous `START`. | **Medium** |
| **Elevation of Privilege** | User-level application stealing global OS keys from HW. | **High** |

---

## 3. DREAD Scoring (Priority Table)

| Threat | Damage | Repro | Exploit | Affected | Disc | **Total** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Key Extraction (Reg Read)** | 10 | 10 | 10 | 10 | 10 | **50** |
| **Tampering (Busy State)** | 8 | 10 | 8 | 5 | 8 | **39** |
| **Interrupt Flooding (DoS)** | 4 | 10 | 8 | 5 | 9 | **36** |
| **Side-Channel Timing** | 9 | 5 | 4 | 10 | 7 | **35** |
| **Information Residue** | 7 | 8 | 6 | 5 | 6 | **32** |

---

## 4. CWE List (Relevant Hardware Weaknesses)

1. **CWE-1271**: Insecure Register Access Control (Reading keys).
2. **CWE-1301**: Insufficient Protection of Hardware State (Tampering during busy).
3. **CWE-385**: Timing Side-Channel.
4. **CWE-226**: Sensitive Information Residue.
5. **CWE-284**: Improper Access Control.

---

## 5. Mitigation Plan (Top 3 Fixes)

1. **Vulnerability:** Key Extraction via Bus Read.
   **Fix:** **Write-Only Key Registers.** Return `32'h0` for all reads to addresses `0x00` through `0x0C`.

2. **Vulnerability:** Data Tampering during Active Encryption.
   **Fix:** **Input Register Locking.** Ignore all writes to Key and Plaintext registers while `FSM == ST_ENC`.

3. **Vulnerability:** Post-Reset Information Residue.
   **Fix:** **Full State Sanitization.** Explicitly clear `state` and `round` registers on any `rst_n` event.

---
*Team Bell Labs | DP3 Week 1 Initial Assessment*
