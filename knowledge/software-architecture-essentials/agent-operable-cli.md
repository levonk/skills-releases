---
type: Practice
title: Agent-Operable CLI Surface
description: Give applications a scriptable CLI or equivalent machine interface so agents can operate them when the task is not specifically about verifying human UX. Keep the UX for humans; expose capabilities, state inspection, and verification hooks through deterministic commands.
tags: [architecture, cli, agent-operability, automation, verification, developer-experience]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
---

# Agent-Operable CLI Surface

## Failure Mode

Applications expose their real capabilities only through a graphical or web
UI. Agents must click through screens to perform routine operational tasks,
making automation brittle, slow, expensive, and difficult to verify. Teams
then either skip end-to-end verification or overuse browser automation for
work that does not need UX validation.

## Practice

Every application should expose a CLI, local API, or equivalent machine
interface for the operations agents and developers need to perform without
judging visual usability. The human interface remains necessary, but it
should not be the only control plane.

A good agent-operable surface provides:

- **Capability discovery** — list commands, resources, operations, and
  machine-readable schemas.
- **Deterministic state inspection** — print current state as structured
  output (`--json` or stable text) without scraping a UI.
- **Explicit mutations** — commands are idempotent where possible, validate
  input before acting, and report the exact change or refusal.
- **Verification hooks** — health checks, invariant checks, smoke tests, and
  evidence export.
- **Non-interactive mode** — machine-friendly prompts disabled or answered
  explicitly by flags/config.
- **Safe defaults** — dry-run, confirmation, least-privilege credentials, and
  auditable logs for destructive operations.
- **UX separation** — use browser/UI automation only when the thing being
  verified is the human experience itself.

### Design Contract

```text
human UX  → usability, accessibility, comprehension, visual behavior
agent CLI → operation, inspection, automation, regression evidence
```

Do not make the CLI a hidden internal backdoor. Treat it as a supported
interface with the same domain invariants, authorization rules, audit trail,
and compatibility discipline as the UI.

## When to Apply

Apply this practice when an application has operations agents may need to
perform repeatedly: create/read/update/delete resources, run jobs, inspect
logs, export state, validate configuration, reproduce bugs, seed fixtures,
or verify deployment health.

Do not use the CLI as a substitute for UX testing. If the requirement is
"users can complete checkout without documentation," test the UI. If the
requirement is "create 50 checkout fixtures and verify backend invariants,"
use the CLI.

## Anti-Patterns

- **UI-only operations** — no supported non-visual path for routine work.
- **Screen scraping as automation** — parsing visual output or clicking
  through unrelated flows to mutate backend state.
- **Unsafe agent escape hatches** — direct database writes or privileged
  endpoints that bypass domain validation.
- **Human-only diagnostics** — state visible in the UI but unavailable as
  structured output.
- **CLI/UX drift** — the machine surface exposes stale operations or uses
  different rules from the UI.

## Related Concepts

- [Configuration System](configuration-system.md) — expose deterministic
  config precedence and validation rather than environment guesswork.
- [Adding New Tools](adding-tools.md) — keep CLI surfaces consistent when
  extending command capabilities.
- [UI Requirements Coverage](https://github.com/levonk/skills-releases/blob/main/knowledge/cicd-testing-practices/ui-requirements-coverage.md) —
  use UI automation for verifying documented human-interface behavior.
- [UX Usability Testing](https://github.com/levonk/skills-releases/blob/main/knowledge/cicd-testing-practices/ux-usability-testing.md) —
  use human-like agents when the human experience is the subject under test.
