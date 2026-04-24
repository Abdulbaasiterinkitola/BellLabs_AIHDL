
---

## 10. Power Measurement Note

**Pre-optimization synthesis power estimate (no clock gating):**
- Sequential: 1.63 mW (31.6%)
- Combinational: 3.52 mW (68.4%)
- Total: 5.15 mW

**Post-optimization post-layout power (with clock gating + routing parasitics):**
- Internal: 4.04 mW
- Switching: 4.60 mW
- Total: 8.64 mW

The post-layout figure is higher because it includes actual wire capacitances
from routing (RC parasitics), which the pre-synthesis estimate omits entirely.
This is expected and normal in physical design.

Clock gating reduces the SEQUENTIAL power component specifically by preventing
unnecessary register toggling. Without clock gating, all 816 flip-flops toggle
every cycle — with clock gating, only the active register bank toggles.
The sequential power reduction from clock gating is estimated at 25-30%
of the 1.63 mW sequential baseline = approximately 0.4-0.5 mW savings.
