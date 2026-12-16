---
type: Practice
title: Authentication and Environment Management
description: Detect CI/SSH/Docker/Codespaces, prevent browser auth in headless terminals, provide API key guidance, centralize environment helpers, and load application configuration through varlock-validated schemas.
tags: [architecture, authentication, environment, ci, headless, api-keys, varlock]
date:
  created: "2026-07-18"
  knowledge-basis: "2026-12-15"
  last-used: "2026-12-15"
---

# Authentication and Environment Management

## Practice

- Detect CI, SSH, Docker, and Codespaces; gate features accordingly.
- Prevent browser-based auth prompts in headless terminals.
- Provide clear API key guidance and secure storage patterns.
- Keep logic centralized; expose helpers for consumers to query environment.
- Use varlock for application environment variables: `.env.schema` is the
  committed source of truth, while `.env` and `.env.local` remain gitignored
  local inputs. Agents inspect through `varlock load --agent` rather than raw
  env-file reads. See
  [Varlock Environment Schema Discipline](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/varlock-env-schema-discipline.md).

## Why

Auth strategies that work in a browser fail silently in CI, SSH sessions, and
containers. Centralized environment detection lets every consumer ask "am I
headless?" once and pick the right auth path — instead of every consumer
re-deriving the answer and getting it wrong in different ways.

## Sources

- Migrated from src/current/rules/software-dev/general/architecture/auth-env.md
