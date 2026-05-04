# DP3 Security Review Document — tqvp_belllabs_aes128

**Team Bell Labs (#63) | University of Lagos, Nigeria**
**Phase: Security Evaluation and Threat Mitigation**

---

## 1. Executive Summary of Security Posture
The initial DP2 design followed a "Function-First" approach, prioritizing PPA and correctness. Consequently, the hardware was highly vulnerable to software-based attacks, specifically the direct extraction of secret keys via the memory-mapped bus. After the DP3 assessment, the design posture has transitioned from **Open (Vulnerable)** to **Hardened (Secure-Interface)**. While logic-level side-channel leakage remains an unmitigated risk for this iteration, the primary software-accessible "holes" have been systematically patched.

## 2. CIA Analysis Table

| Pillar | Threat | Attack Scenario | Impact | Rating |
| :--- | :--- | :--- | :--- | :--- |
| **Confidentiality** | Key Extraction | Software reads register bank `0x00-0x0C`. | Loss of secret data. | **Critical** |
| **Integrity** | Bus Snooping/Tamper | Malicious write to `PLAIN_W` during Round 5. | Result corruption. | **High** |
| **Availability** | FSM Hang | Sending `START` bit during active encryption. | Peripheral Lockup. | **Medium** |

## 3. STRIDE Threat Model Table

| Category | Hardware Attack Scenario | Feasibility |
| :--- | :--- | :--- |
| **Spoofing** | N/A (Simple APB peripheral). | Low |
| **Tampering** | Overwriting keys while FSM is in `ST_ENC` state. | **High** |
| **Repudiation** | N/A (No access logging). | Low |
| **Info Disclosure** | **Key Register Readback** via memory-mapped bus. | **High** |
| **DoS** | **Interrupt Flooding** via continuous start commands. | **Medium** |
| **Elev. Privilege** | Stealing OS keys from HW via user-level read. | **High** |

## 4. DREAD Scoring (Sorted by Severity)

| Threat | Damage | Repro | Exploit | Affected | Disc | **Total** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Key Register Readback** | 10 | 10 | 10 | 10 | 10 | **50** |
| **Power Side-Channel (DPA)** | 9 | 5 | 4 | 10 | 7 | **35** |
| **Bus Snooping (Tampering)** | 8 | 10 | 8 | 5 | 8 | **39** |
| **Information Residue** | 7 | 8 | 6 | 5 | 6 | **32** |

## 5. CWE Mapping Table

| CWE ID | Name | Application to tqvp_belllabs_aes128 |
| :--- | :--- | :--- |
| **CWE-1271** | Insecure Register Access | Direct readability of the 128-bit secret key. |
| **CWE-1301** | Insufficient Protection of HW State | Ability to overwrite data during encryption. |
| **CWE-385** | Timing Side-Channel | Iterative design must stay fixed-time. |
| **CWE-1234** | Improper Power Side-Channel | S-box switching activity leaks information. |

## 6. Overall Security Risk Rating: MEDIUM
**Justification:** While the critical **Key Readback** vulnerability (Score: 50) has been mitigated through interface hardening, the design remains susceptible to **Power Side-Channel Analysis (DPA)** due to the high-density combinational S-boxes. Without advanced masking or dual-rail logic (which are out of scope for this PPA-focused phase), a sophisticated attacker with physical power measurement tools could potentially extract the key. However, for a standard software-only threat model, the risk is now significantly reduced.

---
*Team Bell Labs | Week 1 Security Audit*
