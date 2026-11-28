---
okf_version: "0.2"
---

# Validation Layering

Runtime validation and static validation catch disjoint bug classes. Neither
is sufficient alone, and attaching either to the wrong lifecycle point makes
it meaningless.

## The layers

| Layer | When | Catches | Cannot catch |
|-------|------|---------|--------------|
| Variable lint | pre-commit | undefined refs, empty-default noops, dead definitions | semantic deletions (vars all still defined, output wrong) |
| Static render check | commit time / CI | missing SSIDs/networks/sections in rendered output, lineage sweeps | runtime degradation, hardware state |
| Runtime validation | post-deploy only | beacon failures, mesh loss, cross-node divergence, reload degradation | anything about the *next* change |

## Why runtime checks must not be git hooks

At commit time the routers still run the old config — runtime validation
tests the previous state, not the change. It passes vacuously or blocks
unrelated commits because production happens to be degraded. Runtime
validation has exactly one correct attachment point: chained after deployment
(`import_playbook` at the end of the deploy playbook), where failure is loud
and carries a remediation walkthrough at the moment it's actionable.

## Independence of expectations

Validation whose expectations derive from the same source as the change
cannot catch the change's own regressions — a validation reading the same
reverted vars passes the reverted config. Expectations must come from an
independent source: the intent layer (what networks *should* exist), not the
render inputs.

## Static render checks

Render templates locally (no host contact), assert structure: every
configured SSID appears, mesh sections exist, expected interface count. This
catches semantic deletions that variable lint is blind to — the sweep commit
had perfectly-defined variables rendering a config with entire networks
missing. Fast, offline-safe, correct for hooks/CI.
