# Directory Update Log

## 2026-12-13

* **Update**: Strengthened anti-tautological test guidance into an explicit
  Oracle Falsifiability practice. The instructions now require independent
  expected values, prohibit self-comparisons, implementation-mirrored
  expectations, mock theater, and unreviewed snapshots, require negative
  controls for absence assertions where feasible, and add mutation-sensitivity
  checks. Expanded the tautological-assertions anti-pattern reference with
  mock/reimplementation examples and fixes. Updated the task list and
  Definition of Done so a test is incomplete until its oracle can fail when
  behavior is wrong.
* **Version**: Bumped from 1.0.0 to 1.1.0.

## 2026-07-18

* **Initialization**: Created the `unit-test-writing` skill from the
  `rules/software-dev/general/code-create-unit-tests.md` rule (1 line — a
  reference to Roy Osherove's "The Art of Unit Testing"). Expanded into a
  full skill covering the three pillars, AAA pattern, naming conventions,
  what makes a good unit test, common anti-patterns, and test doubles.
* **Creation**: Authored [SKILL.md.tmpl](SKILL.md.tmpl) with frontmatter,
  base-ai-guidance include, quick start, three pillars, AAA pattern, naming
  convention, good-test checklist, anti-patterns overview, test doubles
  overview, and Roy Osherove's principles summary.
* **Creation**: Authored reference files:
  - [references/roy-osherove-principles.md](references/roy-osherove-principles.md)
    — full principles from "The Art of Unit Testing"
  - [references/test-patterns.md](references/test-patterns.md) — parametrized
    tests, mocks vs stubs vs fakes, fixtures, async testing
  - [references/test-anti-patterns.md](references/test-anti-patterns.md) —
    catalog of anti-patterns with examples and fixes
