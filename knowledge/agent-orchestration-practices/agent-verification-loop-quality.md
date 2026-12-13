---
type: Practice
title: Agent Verification Loop Quality
description: Do not automate loops in which agents produce low-quality work and humans carry the verification burden. First evolve the loop so agents produce verifiable work and verify it themselves; then add triggers that turn the reliable loop into a factory.
tags: [agent-orchestration, verification-loop, automation, quality, factory, triggers, human-review]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
sources:
  - id: cursor-pstack
    resource: "https://github.com/cursor/plugins/tree/main/pstack"
    title: "pstack — quality-focused agent skills and anti-slop operating principles"
---

# Agent Verification Loop Quality

## Failure Mode

A weak loop looks productive because it produces output continuously:

```text
agent writes slop → human verifies it → issues found → repeat
```

Automating this loop scales the wrong thing. Human review becomes the quality
system, reviewers fatigue, subtle defects escape, and the organization learns
to tolerate generated work that cannot defend itself.

## Practice

Before automating an agentic loop, transform it into a verified loop:

```text
agent writes good code → agent verifies it → issues found → agent fixes or escalates
```

Only after this loop is reliable should it become a factory:

```text
external trigger → queued work item → agent implementation → agent verification
  → evidence bundle → bounded human review → merge/deploy → feedback capture
```

### Required Loop Properties

| Property | Question | Evidence |
|----------|----------|----------|
| Verifiable output | Can the agent prove what changed? | Diff, tests, build, checks, screenshots, traces, reproduction |
| Agent-side verification | Does the agent run the relevant checks before handoff? | Command output, test report, machine evidence |
| Failure routing | Can the agent fix ordinary failures without waking a human? | Retry/fix loop with bounded attempts |
| Escalation discipline | Are judgment calls and destructive decisions escalated explicitly? | Human gate only for true judgment/risk |
| Feedback capture | Do found issues update the loop? | New tests, checks, skills, rules, constraints |
| Trigger quality | Does work arrive because a real signal occurred? | External issue, dependency upgrade, customer report, performance regression, usage behavior, standards update |

### Useful Automated Triggers

Once the verified loop is trustworthy, trigger it from real events:

- external bugs or feature requests
- dependency, compiler, platform, or standards upgrades
- customer support issues and incident reports
- performance regressions or application-monitoring anomalies
- usage behavior that shows friction or unmet needs
- security advisories and supply-chain findings
- documentation or API changes in upstream dependencies
- scheduled housekeeping with deterministic objectives and kill criteria

Do not trigger on mere capacity ("the agent is idle"). Idle capacity is not
a reason to generate change.

## Automation Readiness Gate

Automate only when these are true:

1. The task has a clear input, output, owner, and rollback path.
2. The agent can verify success with deterministic checks or explicit
   evidence.
3. Common failure modes are inside the agent's repair competence.
4. Human review is reserved for judgment, risk, and accountability.
5. Repeated lessons have been encoded in structure where possible.
6. The loop has demonstrated acceptable quality on manually triggered runs.

## Anti-Patterns

- **Human as linter** — reviewers repeatedly catch formatting, missing tests,
  broken builds, or other mechanically detectable failures.
- **Token treadmill** — continuous agent activity with no external signal or
  measurable improvement.
- **Review scaling fallacy** — adding more reviewers instead of improving
  generation and verification quality.
- **Hidden quality debt** — counting generated PRs while ignoring reverts,
  review burden, escaped defects, and maintenance cost.
- **Trigger without feedback** — automated work starts but findings never
  improve tests, checks, or instructions.

## Related Concepts

- [Encode Lessons in Structure](encode-lessons-in-structure.md) — recurring
  verification failures become checks, scripts, types, or lint rules.
- [Output Schema Validation](output-schema-validation.md) — validate agent
  outputs before downstream execution.
- [Event-Driven Zero-Token Supervision](event-driven-supervision.md) — wake
  orchestration only when a classified event requires it.
- [Ship and Scout Task Shapes](ship-scout-task-shapes.md) — route delivery
  and investigation work through the correct task shape.
- [Engineering Delivery Metrics](https://github.com/levonk/skills-releases/blob/main/knowledge/product-management-practices/engineering-delivery-metrics.md) —
  use revert rate, review load, escaped defects, and outcomes to evaluate
  whether the factory is improving.
