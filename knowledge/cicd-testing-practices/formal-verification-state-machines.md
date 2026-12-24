---
type: Practice
title: Formal Verification for State Machines and Logic
description: Use TLA+ model checking for state-machine and concurrency properties and Lean proofs for implementation-level logical steps where tests cannot enumerate the important cases. Replay counterexamples against real code and keep verification synchronized with the implementation.
tags: [formal-verification, tla-plus, lean, state-machines, model-checking, proofs, testing, correctness]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-22"
  last-used: "2026-12-22"
sources:
  - id: tla-plus-home
    resource: "https://lamport.azurewebsites.net/tla/tla.html"
    title: "TLA+ Home Page — Leslie Lamport"
  - id: lean-lang
    resource: "https://lean-lang.org/"
    title: "Lean programming language and proof assistant"
  - id: cursor-pstack-statechart
    resource: "https://github.com/cursor/plugins/tree/main/pstack/skills/statechart"
    title: "pstack statechart — check TLA+ models with TLC or audit Lean 4 proofs and render state/proof charts"
  - id: cursor-pstack-create-formal-verification
    resource: "https://github.com/cursor/plugins/tree/main/pstack/skills/create-formal-verification-skill"
    title: "pstack create-formal-verification-skill — choose verification targets and generate project-local verification skills"
  - id: google-anneal
    resource: "https://github.com/google/anneal"
    title: "google/anneal — formal verification for Rust"
---

# Formal Verification for State Machines and Logic

## Failure Mode

Tests check only the cases someone thought to write. State machines,
concurrency, retries, distributed protocols, parsers, and data-structure
invariants often fail only through rare orderings or logical paths. The suite
stays green while the implementation still admits unreachable states,
deadlock, lost transitions, duplicated effects, or invalid logical steps.

## Practice

Use formal methods when the cost of a defect is high and example-based tests
cannot enumerate the important behavior.

### Tool Selection

| Question | Default tool | What it checks |
|----------|--------------|----------------|
| Can events happen in a harmful order? | TLA+ with TLC | State-machine reachability, invariants, deadlock, concurrency/interleaving properties |
| Must a logical step hold for every input or at every size? | Lean 4 proof | Machine-checked theorem, lemma dependencies, missing proof steps |
| Does implementation behavior need bounded generated exploration? | Property-based testing or a code-level verifier | Properties over generated inputs or executable code paths |
| Is this Rust code with a precise implementation-level contract? | google/anneal (alpha, scoped) | Rust program + Lean specification + Lean proof, with Receipt Schema v3 scope/assumption/taint reporting |
| Is the property judgment-based or poorly specified? | None yet | First write a precise invariant or state machine |

TLA+ is the default for modeling state machines and concurrent/distributed
systems. Lean is appropriate when logical correctness can be decomposed into
machine-checked lemmas and proofs. Do not use formal verification as a
substitute for precise requirements; a vague property cannot be proven.

### Workflow

1. **Choose a high-value target** — a promise the code makes where breakage
   harms users and ordinary tests rarely reach the failure.
2. **Write the property in plain language first** — one sentence stating the
   invariant and the harm if it breaks.
3. **Model states and transitions explicitly** — include valid terminal
   states, retries, cancellation, timeout, and failure transitions. Do not
   weaken the invariant to make the model pass.
4. **Check the model** — use TLC for TLA+ state exploration. Inspect every
   invariant violation as a shortest counterexample path.
5. **Prove logical steps** — for Lean, write machine-checked lemmas/proofs
   for every logical step that implementation correctness depends on. Treat
   `sorry`, custom axioms, unchecked native computation, open goals, and
   failing steps as audit findings.
6. **Replay counterexamples against real code** — reproduce each model bug
   as a test or live repro. If it cannot occur, treat the model as wrong
   until proven otherwise.
7. **Record coverage and synchronization** — document which files/functions
   the model or proof describes, the commit at which it was last confirmed,
   and the exact command needed to rerun it.
8. **Keep it cheap to rerun** — one command, pinned tool versions, output in
   plain language, and runtime short enough for relevant changes.

### Rust Implementation-Level Verification

For Rust implementation contracts, use
[Anneal Formal Verification](https://github.com/levonk/skills-releases/blob/main/knowledge/rust-development-practices/anneal-formal-verification.md)
rather than treating Lean as an unstructured proof directory. Anneal connects
the Rust program, out-of-line Lean specification, and proof, then emits a
receipt describing exact scope, assumptions, exclusions, sandbox, and taint.
Because Anneal is alpha and supports only a constrained subset/platform, use
it when those constraints match the target; otherwise choose Miri, property
testing, targeted tests, or review and document why formal coverage is absent.
A configured Anneal lane is blocking for changes inside its scope, but it does
not replace TLA+ reasoning about state orderings or ordinary tests.

### Statechart-Oriented Review

The pstack `/statechart` skill operationalizes this review pattern: it can
check a TLA+ model with TLC or audit a Lean 4 proof, render Mermaid charts of
state movement or proof dependencies, and report shortest bug paths, proof
gaps, failing steps, native-code trust boundaries, and custom axioms. Use it
as a communication and audit layer; it does not replace the underlying TLC
or Lean verification gate.

## Quality Bar

A useful verification artifact is:

- **True to the code** — model steps correspond to real indivisible code
  steps and use repository vocabulary.
- **Able to fail** — a deliberately broken variant violates the property.
- **Honest about scope** — bounds, assumptions, uncovered files, and omitted
  behaviors are explicit.
- **Readable without the tool** — the invariant and counterexample are
  understandable to a reviewer who does not know TLA+ or Lean.
- **Synchronized** — changes to covered code trigger re-review of the model
  or proof.

## Anti-Patterns

- **Modeling the desired system rather than the actual system.**
- **Weakening invariants until the checker passes.**
- **Proof by green checkmark** — reporting success without stating bounds,
  assumptions, or excluded states.
- **Counterexample hoarding** — stopping at a model counterexample instead
  of replaying it against implementation.
- **One-off formalism** — no repeatable command, no owner, no sync commit,
  no integration into review or CI.

## Related Concepts

- [Pre-Commit CI Parity](pre-commit-ci-parity.md) — when a formal check is
  cheap enough, run it consistently in local and CI gates.
- [Property-Based Testing (Rust)](property-based-testing-rust.md) — generated
  input exploration for code-level properties that do not need a full proof.
- [Anneal Formal Verification](https://github.com/levonk/skills-releases/blob/main/knowledge/rust-development-practices/anneal-formal-verification.md) —
  Rust-specific implementation-level proof lane and receipt rules.
- [Testing Across Environments](testing-across-environments.md) — where
  formal verification fits in the broader pre-production and production test
  taxonomy.
- [Agent Verification Loop Quality](https://github.com/levonk/skills-releases/blob/main/knowledge/agent-orchestration-practices/agent-verification-loop-quality.md) —
  agents must verify artifacts before handoff rather than shifting proof to
  human reviewers.
