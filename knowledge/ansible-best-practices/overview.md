---
okf_version: "0.2"
---

# Ansible Best Practices — Overview

These practices share a single root cause: **Ansible's failure modes are
silent.** Undefined variables resolve to empty through `default()` chains,
vault blobs diverge without merge conflicts, firewall includes fail without
errors, wireless reloads corrupt state while reporting success. Every practice
in this bundle exists because something failed quietly and cost hours or days.

The unifying countermeasure is **layered verification with independently
sourced expectations**. A check whose expectations come from the same source
as the change cannot catch the change's own regressions — validation sourced
from reverted vars passes reverted config. Static render checks, runtime
beacon checks, cross-node consistency fingerprints, and vault staleness
guards each have an independent source of truth.

The second theme: **state corruption accumulates where redeployment is
expensive**. OpenWrt wireless reloads, wedged client supplicants, stale vault
lineages — all are states that diverge from their definitions over time.
Clean-slate operations (reboots, network resets, canonical edit paths) are
not workarounds; they are the reliable primitives. Design deploys to use
them rather than incremental mutation where possible.
