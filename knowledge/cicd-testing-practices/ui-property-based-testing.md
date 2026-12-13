---
type: Practice
title: UI Property-Based Testing
description: Use Bombadil-style property-based testing to autonomously explore web and terminal UIs, validating correctness properties instead of only replaying scripted paths. Use it to find harder UI bugs earlier while keeping deterministic requirements coverage and usability testing distinct.
tags: [ui-testing, property-based-testing, bombadil, fuzzing, web-ui, terminal-ui, autonomous-testing]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
sources:
  - id: gh-antithesis-bombadil
    resource: "https://github.com/antithesishq/bombadil"
    title: "Bombadil — property-based testing for web and terminal UIs"
  - id: bombadil-manual
    resource: "https://antithesishq.github.io/bombadil/"
    title: "The Bombadil Manual"
---

# UI Property-Based Testing

## Failure Mode

Scripted UI tests replay the paths the team already imagined. They miss
unexpected orderings, repeated interactions, unusual state transitions, and
combinations of valid actions that violate implicit assumptions. Conventional
UI suites also become brittle when they focus on selectors and implementation
details rather than correctness properties.

## Practice

Use property-based UI testing to autonomously explore interaction sequences
and validate explicit correctness properties. Bombadil is the current
reference implementation: it targets web and terminal UIs, runs locally, in
CI, and inside Antithesis, and is designed to find harder bugs earlier.

### Property Examples

A UI property should remain true across many possible interaction sequences:

- The user cannot enter a state the domain says is impossible.
- Every visible destructive action requires the promised confirmation or
  authorization.
- A submitted form is never processed twice as two independent successful
  operations.
- Cancel, undo, retry, timeout, and navigation transitions preserve the
  documented state machine.
- Validation errors do not erase unrelated user input.
- The application never deadlocks in a state with no valid recovery action.
- Terminal UI state remains coherent after resize, interrupt, redraw, and
  cancellation.

### Relationship to Other UI Checks

| Practice | Question answered | Cost/profile |
|----------|-------------------|--------------|
| [UI Requirements Coverage](ui-requirements-coverage.md) | Are documented requirements represented and reachable? | Deterministic, cheap, no AI tokens |
| [UX Usability Testing](ux-usability-testing.md) | Can a user accomplish the task without documentation? | AI/human-like judgment, BYOK or human review |
| UI property-based testing | Do correctness properties hold across explored interaction sequences? | Generated/autonomous exploration, potentially compute-heavy |

These are complements, not substitutes. Requirements coverage proves presence,
property-based testing explores behavior, and usability testing evaluates
human comprehensibility.

### Adoption Path

1. Model the UI state machine and identify correctness invariants.
2. Add deterministic smoke and requirements coverage first so the application
   is basically navigable.
3. Introduce property-based exploration for high-risk flows: checkout,
   authentication, permissions, editing, synchronization, destructive actions,
   retries, cancellation, terminal interaction.
4. Save minimized failing sequences as regression tests.
5. Run broader exploration in CI or nightly depending on cost.
6. Feed every newly found failure back into explicit properties, state-machine
   constraints, or deterministic regression tests.

## Anti-Patterns

- **Exploration without properties** — random clicking that produces noise
  but no correctness claim.
- **Unbounded nightly fuzzing** — expensive runs with no triage owner or
  regression conversion.
- **Selector-first properties** — assertions tied to implementation structure
  rather than user-visible state or domain invariants.
- **Ignoring minimized failures** — treating exploratory findings as flaky
  instead of reducing them into reproducible cases.
- **Replacing usability judgment** — assuming correctness exploration proves
  the UI is understandable.

## Related Concepts

- [Formal Verification for State Machines and Logic](formal-verification-state-machines.md) —
  use TLA+ or Lean when the state machine itself needs exhaustive or
  machine-checked reasoning.
- [Fast Test Feedback](fast-test-feedback.md) — split expensive exploratory
  runs from fast pre-merge checks.
- [Testing Across Environments](testing-across-environments.md) — where UI
  property testing fits within pre-production verification.
