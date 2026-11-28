---
okf_version: "0.2"
---

# Variable Wiring Lint

Ansible variable failures are silent by design: undefined variables in many
contexts render as empty strings through `default()` chains. A rotation can
deploy successfully with a missing key producing an empty password, and
nothing errors. Lint both directions of the wiring.

## The bug classes

1. **Bare references** — var templated but defined nowhere: runtime error or
   dead code depending on context.
2. **Empty-default silent-noops** — `{{ vault_x | default('') }}`: the var
   referenced, undefined, and the empty default makes it silently deploy
   wrong. This is the worst class: a missing tailscale auth key deployed as
   empty string and the node never joined the tailnet.
3. **Optional override hooks** — `default('')` where empty is intentional
   (a hook point). Distinguish by whether a real fallback chain exists.
4. **Dead definitions** — vars defined in vault/group_vars/defaults with
   zero consumers: drift evidence or broken wiring (someone defined the key,
   nothing consumes it).

## Extraction pitfalls

- Fallback targets inside expressions don't count as uses by naive scanning:
  `{{ x | default(infra_port_dns_host) }}` must register *both* `x` and
  `infra_port_dns_host` — otherwise entire variable registries look dead
  (989 phantom hits vs 541 real ones in practice).
- `when:`/`until:` clauses reference variables outside `{{ }}` template
  markers.
- Vault keys must be auto-extracted as definitions (e.g. via a
  `view-vault.sh --keys` helper) or every vault-backed reference reports
  undefined.

## Adoption pattern

Don't gate on the total — baseline existing violations
(`rule:varname` per line), block only *new* violations in hooks/CI. The
baseline becomes the triage burn-down list; delete lines as violations are
fixed or the suppression outlives the problem.
