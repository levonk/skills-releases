---
type: Log
title: Bundle Update Log
description: Chronological history of updates to the AI Primitives knowledge bundle.
tags: [log, history]
date:
  created: "2026-07-12"
  knowledge-basis: "2026-07-11"
  last-used: "2026-07-11"
---

# Bundle Update Log

## 2026-12-13
* **Update**: Updated [cross-domain/agent-integration-standards.md](cross-domain/agent-integration-standards.md)
  so generated integration examples no longer treat `npx -y` as a normal
  no-global-install path. The page now uses `pnpm dlx` / `uvx` and explicitly
  requires translating upstream `npx` examples, matching
  [Package Manager Command Discipline](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/package-manager-command-discipline.md).

## 2026-09-09
* **Ingest**: Added [cross-domain/agent-plugins-spec.md](cross-domain/agent-plugins-spec.md)
  — concept page documenting the agentplugins/agent-plugins-spec v1.0.0, an
  open vendor-neutral packaging standard for Agent Skills and MCP servers.
  Maps the spec's plugin package model (`plugin.json` manifest with closed
  schema, fixed component locations `skills/` and `mcp.json`, containment
  rules, narrowest-failure-boundary resilience pattern) onto the skills-src
  primitive system. Documents the agentskills.io SKILL.md format (required
  `name` + `description`, optional `license`/`compatibility`/`metadata`/
  `allowed-tools`, progressive disclosure) that the spec defers to.
  Identifies five divergences: (1) no `plugin.json` manifest in skills-src,
  (2) SKILL.md frontmatter is a rich superset not portable to conformant
  clients, (3) `name` must match parent directory (skills-src allows
  divergence), (4) no agent component type — the spec explicitly excludes
  agents as "too client-specific for a stable portable contract," a data
  point for the portability of the agent primitive, (5) different
  distribution mechanism (vercel-labs/skills CLI vs plugin directories).
  Includes a three-way comparison table (agent-plugins spec vs vercel/eve
  vs skills-src) showing how all three are "convention over configuration"
  designs that agree on core primitives but standardize different layers
  (packaging vs runtime vs authoring). Extracts six design lessons
  (manifest as conformance floor, closed schema with extensions escape
  hatch, fixed locations over manifest configuration, narrowest-failure-
  boundary resilience, agents too client-specific for v1, secrets are not
  portable). Sources: agent-plugins spec 1.0.0, agentskills.io
  specification, spec Design Decisions section.
* **Update**: Listed the new cross-domain page in [index.md](index.md) and
  [overview.md.tmpl](overview.md.tmpl).

## 2026-08-03
* **Update**: Expanded [comparison/model-assessment.md](comparison/model-assessment.md)
  from twelve to twenty-two criteria. Added ten new criteria covering the
  gaps most likely to block a production deployment that passed the
  original twelve:
  - **Context window (input + output caps)** — input and output share the
    budget but have separate caps; long-context surcharge above a threshold;
    lost-in-the-middle degradation. Reference table for Gemini 3.1 Pro,
    GPT-5.5, Claude Opus 4.7, DeepSeek V4 Pro, Grok 4.20, Llama 4 Maverick.
  - **Data privacy and retention** — training on inputs vs. retention for
    abuse monitoring vs. zero-data-retention (ZDR); ZDR eligibility by
    feature; OpenAI/Anthropic/Google data-controls pages.
  - **Throughput and latency** — TTFT, inter-token latency, aggregate
    tokens/sec; benchmark with the workload's prompt distribution, not a
    synthetic benchmark.
  - **Rate limits and concurrency** — RPM, TPM, concurrency as independent
    binding limits; cache-aware ITPM (Anthropic); batch quota as a separate
    pool; OpenAI tiers 1–5.
  - **Compliance and data residency** — SOC 2, ISO 27001, HIPAA readiness
    vs. certification (no such thing as HIPAA certification, only BAAs);
    regional processing endpoints at a price uplift.
  - **Fine-tuning and customization** — full FT, LoRA/QLoRA, continued
    pretraining, provider-hosted fine-tuning, distillation; portable vs.
    locked snapshots; license restrictions on derivative distribution.
  - **Structured output** — JSON mode (syntax-only) vs. JSON schema
    enforcement vs. grammar constraints vs. regex; decoded vs. validated
    constraints; distinct from tool calling.
  - **Safety and refusal behavior** — over-refusal rate on legitimate
    requests; trained refusals vs. filter refusals; system-prompt safety
    overrides; agentic tool-call refusals.
  - **Vendor viability and deprecation policy** — notice periods by model
    class (OpenAI: 6 months GA, 3 months specialized, 2 weeks preview;
    Anthropic: 6 months from deprecation announcement); lifecycle status
    (active/legacy/deprecated/retired); vendor runway assessment.
  - **Release cadence and versioning** — point releases vs. silent updates;
    old-version retention; version pinning (`model-2026-07-15` vs.
    `model-latest`); reproducibility.
  Also improved two existing criteria: **#9 tools** → "Tools and Runtime
  Integration" (added runtime/parser integration and agent-framework
  integration, cross-linking the runtime-selection page); **#10 modalities**
  (added native vs. routed distinction and modality-specific context-token
  consumption). Updated the criterion map, assessment workflow (evidence
  now includes 14 and 17; cost now includes 15 and 16; fit now includes 13,
  18, 19, 20; adoption now includes 21 and 22), anti-patterns (six new
  anti-patterns for context, privacy, throughput, structured output,
  deprecation, versioning), and review triggers (five new triggers for
  deprecation, compliance, QPS, retention, and structured-output
  requirements). Added sources: OpenAI data-controls, Anthropic data
  retention, Gemini ZDR, OpenAI rate limits, Anthropic rate limits, OpenAI
  deprecations, Anthropic deprecations, Anthropic deprecation commitments,
  and a 2026 context-window guide.
* **Ingest**: Added [comparison/model-assessment.md](comparison/model-assessment.md)
  — concept page documenting a twelve-criterion framework for assessing an
  LLM before adoption. Covers benchmark methodology disclosure (scores must
  ship with the methodology, not just the table), open weights vs open model
  (OSAID 1.0) vs neither, active vs total parameter counts for MoE models
  (with reference points for Mixtral, DeepSeek-V3, Qwen3-235B, GLM-5.2),
  on-disk model size at the chosen quantization, license and weights
  availability verification via the Hugging Face API (the 60-second check
  that catches decoy repos with high likes and zero shards), published
  per-million-token pricing (input, cached input, cache writes, output),
  independent third-party evaluations (HELM, LMArena, Artificial Analysis —
  vendor blogs do not count), languages supported, tools supported,
  modality coverage (image, text, audio, video — distinguishing "accepts"
  from "generates"), max knowledge basis date (cutoff vs release date), and
  Hugging Face adoption stats (downloads, likes, derivatives). Each criterion
  pairs the question to ask with the verification step and the failure mode
  it catches. Includes a criterion map, an assessment workflow ordering
  (weights check → evidence → cost → fit → adoption), common anti-patterns,
  and review triggers. Sources: Stanford CRFM HELM, LMArena, Artificial
  Analysis, Presenc AI open-weight license landscape, LockML license guide,
  OSI OSAID 1.0, the DeepSeek-V3 technical report, and OpenAI/Anthropic
  pricing pages.
* **Update**: Listed the new comparison page in [index.md](index.md).

## 2026-08-02 (update)
* **Update**: Updated [comparison/llm-runtime-selection.md](comparison/llm-runtime-selection.md)
  with two new sections distilled from a levonk-ai-playground implementation
  session:
  - **Model Download Sharing** — documents that model weights on disk are
    runtime-agnostic (standard HuggingFace format in the shared HF cache);
    both SGLang and vLLM mount the same `huggingface` cache directory, so
    switching runtimes does not require re-downloading models. Includes a
    shared-vs-runtime-specific cache mount table and the quantization
    compatibility caveat (download is shared, but kernel support is
    runtime-specific).
  - **Quantization Format Comparison** — adds a llama.cpp column to the
    quant support matrix and provides per-quant scoring (1-100 scale, 1=best)
    with visual indicators (🏆 ✅ - ⚠️ 🛑) across four dimensions: accuracy,
    VRAM footprint, throughput, and performance-per-size ratio. Splits
    quant-inherent characteristics (accuracy, VRAM — same across runtimes)
    from runtime-dependent performance (throughput, perf/size — differs by
    runtime). Includes a selection shortcut for the common in-VRAM case.
  Added three new sources: SGLang server arguments reference, SGLang
  installation docs (image tag pinning), and the levonk-ai-playground
  runner-lib.sh runtime-agnostic runner library.

## 2026-08-02
* **Ingest**: Added [comparison/llm-runtime-selection.md](comparison/llm-runtime-selection.md)
  — concept page documenting scenario-driven LLM runtime selection on a
  single GPU box (NVIDIA DGX Spark GB10 128GB). Distilled from
  ADR-202608021744 in levonk-ai-playground. Covers five runtimes across
  non-overlapping scenario classes: SGLang (cu130 default for supported
  in-VRAM models needing max throughput on Blackwell), vLLM (fallback for
  models/quants/parallelism SGLang does not support or where production
  maturity wins), llama.cpp/ggml (first-mover for brand-new architectures
  and GGUF-only quants not yet in the server runtimes), Colibri (frontier
  MoE that must stream experts from NVMe and cannot fit in 128GB VRAM),
  and Glom (sandboxed code execution for code-model output). Includes a
  scenario-to-runtime mapping, per-model-type defaults, a full runtime
  comparison matrix, a selection decision tree, operational notes per
  runtime, agent-loop integration (all runtimes expose OpenAI-compatible
  APIs on different host ports), common anti-patterns, and review triggers.
* **Update**: Listed the new comparison page in [index.md](index.md).

## 2026-07-29
* **Ingest**: Added [cross-domain/agent-integration-standards.md](cross-domain/agent-integration-standards.md)
  — concept page documenting the three cross-domain agent-integration
  standards from ADR-20260607001 v5.0.0: skill emission via `--gen-skill`,
  coding-agent hook wiring with per-agent `config.toml` preferences, and
  non-user-identifiable telemetry. Maps each standard onto the primitive
  system (skill emission → Skills, hook wiring → Hooks + Memory, telemetry
  boundary → Rules), cross-links the canonical ADR and the Rust-specific gist
  in rust-development-practices, and names apmw as the canonical reference
  implementation.
* **Update**: Listed the new cross-domain page in [index.md](index.md).

## 2026-07-28
* **Ingest**: Added [cross-domain/eve-filesystem-agents.md](cross-domain/eve-filesystem-agents.md)
  — concept page documenting vercel/eve, a filesystem-first framework for
  durable AI agents. Maps eve's `agent/` layout (instructions, tools, skills,
  subagents, channels, schedules, evals) to the skills-src primitive system,
  extracts transferable design lessons (path-as-name, subagents as a
  first-class slot, evals as a peer directory), and contrasts filesystem-first
  vs template-first composition.
* **Update**: Added eve as a source to [primitives/agents.md](primitives/agents.md)
  and [composition/composition-chain.md](composition/composition-chain.md),
  with a "Real-World Reference" section in agents.md and a "Real-World
  Composition" note in the Layer 5 (Agents) section of the composition chain.
* **Update**: Listed the new cross-domain page in [index.md](index.md).

## 2026-07-26
* **Migration**: Migrated bundle from OKF v0.1 to OKF v0.2 — bumped `okf_version` in index.md, migrated `# Citations` body sections to `sources` frontmatter with footnote attribution per §13.1, (migrated `timestamp` to `generated` if applicable).

## 2026-07-18
* **Cross-link**: Added [cross-domain/tech-decision-risk-assessment.md](cross-domain/tech-decision-risk-assessment.md)
  — stub reference page pointing to the canonical risk hierarchy in
  software-architecture-essentials. Adds AI-agent-specific application
  guidance: place each path on the hierarchy before recommending, pair with
  the AI + human timeline estimate format, name specific reasons when
  deviating from the lower-risk path.
* **Cross-link**: Added [cross-domain/ai-human-timeline-estimates.md](cross-domain/ai-human-timeline-estimates.md)
  — stub reference page pointing to the canonical four-axis estimate format
  in software-architecture-essentials. Adds AI-agent-specific application
  guidance: do not report "X days of engineering", report on four axes
  (AI execution, human review, verification, tail risk); distinguish what
  collapses with AI from what does not.
* **Update**: Added "Cross-Domain Principles (cross-links)" section to
  [index.md](index.md) listing both stub pages.

## 2026-07-12
* **Initialization**: Created the AI Primitives knowledge bundle at `src/current/knowledge/ai-primitives/`.
* **Creation**: Created bundle root `index.md` with `okf_version: "0.1"` and full catalog.
* **Creation**: Created `overview.md` synthesis document.
* **Creation**: Created 10 primitive definition concept documents (committees, agents, skills, workflows, templates, prompts, memory, rules, hooks, snippets).
* **Creation**: Created full comparison matrix (`comparison/primitive-comparison.md`) with all dimensions.
* **Creation**: Created composition chain document (`composition/composition-chain.md`) documenting templates → prompts → workflows → skills → agents → committees.
* **Creation**: Created 12 upsert skill reference documents covering the full upsert family.
* **Creation**: Created build-system docs (templater, dependencies).

## 2026-07-11
* **Research**: Explored the skills-src repo structure, reading AGENTS.md, developer guide, all upsert skill sources, agent/committee/workflow/template/prompt/rule/hook/snippet/context structures.
