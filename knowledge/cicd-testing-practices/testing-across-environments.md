---
type: Practice
title: Testing Across Environments
description: Separate pre-production verification, deployment tests, release tests, and post-release production learning. Choose the cheapest environment that can falsify each risk, and preserve production techniques as controlled learning systems rather than substitutes for pre-production quality.
tags: [testing, ci-cd, production-testing, deployment, release, verification, observability, canary, chaos, monitoring]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
---

# Testing Across Environments

## Failure Mode

Teams treat "testing" as one undifferentiated phase before release. Important
risks are either over-tested in slow pre-production suites or never tested
until customers encounter them. Production verification then becomes either
forbidden dogma ("never test in production") or an excuse ("we will catch it
in prod"), rather than a deliberate layered system.

## Practice

Choose the cheapest environment that can falsify each risk, then layer the
environments. A risk belongs later only when earlier environments cannot
realistically reproduce it.

## Pre-Production Testing

Use pre-production testing for correctness, regression, security, usability,
and performance risks that can be isolated before real users are exposed.
Every pre-production test must have a meaningful oracle; otherwise additional
test count adds false confidence rather than evidence. See
[Meaningful Test Oracles](meaningful-test-oracles.md).

| Type | Primary question |
|------|------------------|
| Unit tests | Does this small behavior unit meet its contract? |
| Functional tests | Does a user-facing function produce the required result? |
| Component tests | Does an isolated component render/behave correctly? |
| Fuzz tests | Do malformed or unexpected inputs crash or violate boundaries? |
| Property-based tests | Do correctness properties hold across generated inputs? |
| Formal verification | Do state-machine or logical properties hold across the modeled/ proven scope? |
| Static analysis | Do lint, types, compiler, dependency, and import checks reject known defects? |
| Mutation tests | Do the tests detect injected behavior changes, proving their oracles are strong enough to fail? |
| Coverage tests | Which code paths or requirements lack test evidence? |
| Benchmark tests | Does performance meet a reproducible local threshold? |
| Contract tests | Do producers and consumers preserve agreed interfaces? |
| Lint tests | Are mechanically enforceable conventions satisfied? |
| Acceptance tests | Does the feature satisfy agreed acceptance criteria? |
| Regression tests | Do previously fixed defects stay fixed? |
| Smoke tests | Does the system start and perform its most important basic action? |
| Usability tests | Can users accomplish tasks without undocumented knowledge? |
| UI/UX tests | Are user-interface requirements and states correct? |
| Penetration tests | Can attackers exploit the exposed system? |
| Threat modeling | What abuse cases and trust boundaries must design address? |
| Performance tests | Does the implementation meet latency, throughput, and resource targets? |

Do not interpret this list as "run every kind on every commit." Split fast,
deterministic checks from expensive deep checks. Keep pre-merge feedback fast;
move slower suites to nightly, release candidate, or targeted pipelines.

## Deployment Tests

Deployment tests answer whether the artifact and environment fit together.
They belong after packaging and before or during traffic exposure.

| Type | Primary question |
|------|------------------|
| Integration tests | Do deployed services and dependencies interoperate? |
| Tap compare | Does the new output match or intentionally differ from a reference output? |
| Load tests | Can the deployed system handle expected load? |
| Shadowing | How does the new system behave on copied or mirrored production input without user impact? |
| Config tests | Are environment variables, secrets, flags, permissions, and service configuration correct? |
| Soak tests | Does the system degrade over extended runtime through leaks, fragmentation, or resource exhaustion? |

## Release Tests

Release tests control exposure while the change reaches real traffic.

| Type | Primary question |
|------|------------------|
| Canarying | Does a small exposed cohort behave safely before broad rollout? |
| Monitoring | Are health, errors, latency, saturation, and business signals visible? |
| Traffic shaping | Can exposure be increased, decreased, routed, or halted deliberately? |
| Feature flagging | Can the feature be enabled, disabled, or segmented independently of deployment? |
| Exception tracking | Are crashes and runtime exceptions captured with actionable context? |

## Post-Release Tests

Post-release testing converts production behavior into controlled learning.

| Type | Primary question |
|------|------------------|
| Tee-ing | Can production input be duplicated to compare systems or versions safely? |
| Profiling | Where is runtime CPU, memory, I/O, or allocation cost actually spent? |
| Logs and events | What evidence does the system emit about behavior and failure? |
| Chaos testing | Does the system survive injected dependency, network, instance, or availability failures? |
| Monitoring | Are service-level and user-visible health signals still within budget? |
| A/B tests | Which variant produces the intended product or user outcome? |
| Tracing | How do requests move across services and where do latency/failure arise? |
| Dynamic exploration | Can automated exploration discover unexpected behavior in the live system safely? |
| Real user monitoring | What performance and errors do actual users experience? |
| Auditing | Are security, compliance, access, and operational controls being followed? |
| On-call experience | Can humans detect, understand, mitigate, and learn from production events without heroics? |

## Operating Rules

1. **Use production for production-only questions.** Real scale, real data
   shape, real dependency behavior, real users, and long-duration effects may
   require production evidence. Do not use production to compensate for missing
   pre-production checks.
2. **Control blast radius.** Prefer shadowing, flags, canaries, traffic
   shaping, and rollback before broad exposure.
3. **Make observability part of the release.** If the release cannot be
   detected, explained, and reversed, it is not ready.
4. **Close the loop.** Production discoveries become regression tests,
   stronger contracts, better monitoring, feature-map updates, or customer
   discovery questions.
5. **Protect the customer.** Production testing must have explicit ownership,
   guardrails, data handling rules, and stop conditions.

## Anti-Patterns

- **Monolithic test phase** — every check runs at the same time with no
  environment-specific purpose.
- **Production fatalism** — skipping pre-production verification because
  "production will tell us."
- **Pre-production maximalism** — trying to reproduce all production reality
  before any controlled exposure, making delivery too slow to learn.
- **Unowned chaos** — fault injection without hypotheses, guardrails, or
  learning review.
- **Monitoring without release control** — seeing damage but lacking flags,
  rollback, or traffic shaping to stop it.

## Related Concepts

- [Meaningful Test Oracles](meaningful-test-oracles.md) — prevent
  tautological tests and unfalsifiable gates across every environment.
- [Fast Test Feedback](fast-test-feedback.md) — split fast and slow checks
  without weakening the quality gate.
- [Formal Verification for State Machines and Logic](formal-verification-state-machines.md) —
  deep pre-production verification for state and logic properties.
- [UI Property-Based Testing](ui-property-based-testing.md) — exploratory UI
  correctness testing before production.
- [UI Requirements Coverage](ui-requirements-coverage.md) and
  [UX Usability Testing](ux-usability-testing.md) — complementary UI quality
  gates.
- [Engineering Delivery Metrics](https://github.com/levonk/skills-releases/blob/main/knowledge/product-management-practices/engineering-delivery-metrics.md) —
  measure escaped defects, downtime, reverts, and real user outcomes across
  the full system.
- [Shift-Left Cost of Change](https://github.com/levonk/skills-releases/blob/main/knowledge/software-architecture-essentials/shift-left-cost-of-change.md) —
  choose the cheapest layer capable of discovering each defect.
