---
okf_version: "0.2"
---

# OpenWrt Wireless Reload Degradation

On consumer-grade OpenWrt hardware (Linksys Velop WHW03v2 and similar),
`wifi` reloads after config changes leave radios half-initialized: some BSS
interfaces return, others never come up. UCI commits clean, Ansible reports
green, the config file is correct — and interfaces simply don't exist
(`phy0-ap1`/`phy0-ap2` gone from `iw dev`). Clean reboots reliably bring up
everything in ~105 seconds.

## Evidence pattern

- Deploy with wireless reload: trusted SSIDs up, IoT/guest/mesh missing or 5GHz down
- Missing interfaces persist across hours of uptime — not a settling problem
- Clean reboot: everything returns in under 2 minutes
- BUT: a reboot cannot restore what was never rendered. If interfaces are
  missing after a *clean* boot, check the rendered config first — the cause
  is upstream (config lineage), not radio state.

## Operational consequences

- Post-deploy validation must check **beacons per interface** (`iw dev`,
  SSIDs may contain spaces — parse carefully), not just UCI state.
- Long-term: replace wireless reloads in the deploy role with reboot or a
  full `wifi down`/`up` cycle plus post-checks. Detecting degradation after
  the fact is strictly worse than not causing it.
- Client-side red herring: a failing client join producing zero log entries
  on *both* APs means the client never transmitted — wedged client
  supplicant (fix: Reset Network Settings), not an AP fault. One negative
  result at one AP proves nothing if clients may be nearer the other node.
