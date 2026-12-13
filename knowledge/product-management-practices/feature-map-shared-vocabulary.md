---
type: Practice
title: Feature Map Shared Vocabulary
description: Create a shared vocabulary for every feature by mapping the feature itself, how users reach it, and what proves it works. Use the map across planning, architecture, implementation, testing, release, and customer discovery.
tags: [product-management, feature-map, shared-vocabulary, requirements, acceptance-criteria, user-journey, verification]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
---

# Feature Map Shared Vocabulary

## Failure Mode

Product, design, engineering, QA, support, and agents use the same feature
name to mean different things. Implementation begins before the user path is
clear, tests assert implementation details rather than user-visible proof,
and release review discovers that nobody agreed on what "done" meant.

## Practice

For every feature, write a compact feature map with three required parts:

```text
feature → how users reach it → what proves it works
```

| Element | Question | Concrete output |
|---------|----------|-----------------|
| Feature | What user-visible capability exists? | Stable feature name, user outcome, boundaries, non-goals |
| Reachability | How does a user get to it? | Entry points, navigation path, permissions, states, empty/error cases |
| Proof | What evidence shows it works? | Acceptance checks, telemetry, verification owner, release evidence |

### Minimum Template

```markdown
## Feature map: <name>

- User outcome:
- Users / roles:
- Entry points:
- Happy path:
- Empty, error, loading, permission, and offline states:
- Proof it works:
  - deterministic checks:
  - UX/usability checks:
  - production evidence:
- Out of scope:
```

The vocabulary is shared when all participants can answer:

1. What is the feature?
2. Where does the user start?
3. What must the user be able to do?
4. What state proves success?
5. Which machine check or human observation proves that state?

### Use Across the Lifecycle

- **Planning** — scope the feature and reject ambiguous work.
- **Architecture** — identify domain objects, state transitions, boundaries,
  and ownership.
- **Implementation** — preserve the user-visible meaning while internals
  change.
- **Testing** — derive deterministic coverage, usability checks, and release
  evidence.
- **Release** — decide what to monitor, flag, canary, or roll back.
- **Customer discovery** — compare intended reachability and proof with how
  customers actually find and use the feature.

## Anti-Patterns

- **Name-only features** — a roadmap item with no reachable user path.
- **Implementation-proof confusion** — tests prove internal wiring, not a
  user-visible result.
- **Documentation-dependent usability** — users need instructions because
  the UI itself does not make the feature discoverable.
- **Release without proof ownership** — nobody knows which check, dashboard,
  or user observation determines success.
- **Frozen vocabulary** — the map is not updated when the implementation or
  user journey changes.

## Related Concepts

- [Requirements](requirements.md) — requirements feed the feature map but do
  not replace a shared user-path model.
- [Shipping and Measuring Products](shipping-and-measuring.md) — release
  metrics build on explicit proof of success.
- [Customer Development](customer-development.md) — discovery tests whether
  the mapped feature and path match real user needs.
- [UI Requirements Coverage](https://github.com/levonk/skills-releases/blob/main/knowledge/cicd-testing-practices/ui-requirements-coverage.md) —
  deterministic checks that documented UI requirements are represented.
- [UX Usability Testing](https://github.com/levonk/skills-releases/blob/main/knowledge/cicd-testing-practices/ux-usability-testing.md) —
  tests whether users can accomplish the mapped task without documentation.
