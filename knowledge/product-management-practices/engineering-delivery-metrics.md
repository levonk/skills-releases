---
type: Practice
title: Engineering Delivery Metrics
description: Measure software delivery as a connected system — output, quality, reliability, flow, product outcomes, and application performance — rather than optimizing one visible count such as lines of code or PR throughput.
tags: [product-management, engineering-management, metrics, delivery, quality, reliability, productivity, measurement]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
---

# Engineering Delivery Metrics

## Failure Mode

Teams choose a few easy-to-count metrics — lines of code, PRs created, or
stories closed — and then manage as if those counts were productivity. The
metrics become targets, behavior distorts, quality moves downstream, and the
organization loses sight of whether shipped software works and matters.

## Practice

Use a balanced metrics portfolio. Every metric should have a stated decision
it informs, a quality counterweight, and a review cadence.

| Category | Useful measures | Use | Primary distortion risk |
|----------|-----------------|-----|--------------------------|
| Output size | Lines of code, files touched, features, stories | Describe scope and complexity, never productivity by itself | Rewards volume and copy-paste |
| Flow | PRs created/shipped, review latency, release frequency, cycle time | Find bottlenecks in delivery flow | Rewards tiny or low-value PRs |
| Release | Releases created/shipped, rollback rate, revert rate, deployment failure rate | Measure release health and recovery | Hiding reverts, delaying necessary rollback |
| Defects | Issues found, discovered, escaped, fixed; defect age; regression recurrence | Measure detection quality and learning | Closing rather than fixing |
| Deterministic assurance | Lint/type/compiler status, test pass rate, coverage, mutation score, contract checks, formal checks | Measure machine-verifiable quality | Coverage without meaningful assertions |
| Reliability | Downtime, incident count/severity, error budget, time to detect/restore | Measure production trust | Underreporting incidents |
| Productivity | PRs per dev or team, lead time, focus time, blocked time | Diagnose system capacity, not individual worth | Surveillance and gaming |
| App performance | Latency, throughput, resource use, core user-flow timing, real-user monitoring | Measure user-visible technical performance | Lab metrics that miss real usage |
| Product outcomes | Activation, adoption, retention, task success, customer discovery findings | Measure whether the work matters | Vanity usage counts |

### Interpretation Rules

1. **Pair flow with quality.** PR throughput is meaningful only with revert
   rate, escaped defects, downtime, and regression recurrence.
2. **Pair speed with outcomes.** Faster shipping is not improvement if the
   feature is unused, unusable, or harmful.
3. **Treat lines of code as cost.** Sometimes more code is necessary, but
   code is an asset with maintenance liability; it is never intrinsically
   productivity.
4. **Use revert rate as a learning signal.** Reverts can indicate unsafe
   releases, weak verification, unclear requirements, or healthy fast
   recovery. Interpret by cause, not as a standalone score.
5. **Separate discovery from confirmation.** Metrics can detect anomalies;
   customer interviews and incident reviews explain why.
6. **Do not rank individuals with system metrics.** Team-level measures are
   for improving the system. Individual evaluation requires context the
   metric cannot see.

## Review Questions

- Which stage first detected each escaped defect, and what cheaper check was
  missing?
- Did shipped PRs produce the intended feature behavior and user outcome?
- Are reverts clustered around specific subsystems, authors of change, or
  missing test categories?
- Is downtime caused by deploys, external dependencies, load, or latent
  defects?
- Which deterministic checks exist, which are missing, and which are noisy?
- Does application performance match what real users experience?

## Anti-Patterns

- **Single-number productivity** — PRs per dev or lines of code as a proxy
  for value.
- **Vanity delivery** — high release count with poor reliability or low
  adoption.
- **Quality washing** — coverage or deterministic checks reported without
  escaped-defect and incident context.
- **Invisible reverts** — deleting bad PRs or reverting outside the normal
  history so the rate looks low.
- **Metric-only management** — no incident narrative, customer evidence, or
  technical review behind the numbers.

## Related Concepts

- [Shipping and Measuring Products](shipping-and-measuring.md) — product
  shipping discipline and user-facing measurement frameworks.
- [Feature Map Shared Vocabulary](feature-map-shared-vocabulary.md) — define
  the feature, user path, and proof before measuring delivery.
- [Customer Development](customer-development.md) — use discovery evidence
  to explain whether delivered work matters.
- [Shift-Left Cost of Change](https://github.com/levonk/skills-releases/blob/main/knowledge/software-architecture-essentials/shift-left-cost-of-change.md) —
  interpret defect-discovery stage as a cost signal.
