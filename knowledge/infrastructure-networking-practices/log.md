# Directory Update Log

## 2026-12-15

* **Creation**: Authored [transient-write-storage-placement.md](transient-write-storage-placement.md). Transient and write-heavy local network-service paths belong on replaceable spinning-disk storage; non-replaceable integrated flash is reserved for low-churn system data. Source: operator storage-placement directive 2026-12-15.

## 2026-11-15

* **Creation**: Authored [tailscale-reauth-identity-loss.md](tailscale-reauth-identity-loss.md) — interactive tailscaled re-auth registers a new user-owned node (loses tags → ACL drops all TCP while `tailscale ping` still succeeds). Source: Postiz deployment incident 2026-11-15 (dtop202311 unreachable tailnet-side; Windows firewall exonerated).

## 2026-10-13

* **Creation**: [need-gated-handoff.md](need-gated-handoff.md) — new concept:
  the managed-host instance of
  [pre-prime-and-probe](https://github.com/levonk/skills-releases/blob/main/knowledge/software-architecture-essentials/pre-prime-and-probe.md) —
  probe each install requirement's satisfaction state (TCC.db, `launchctl
  print`), automate satisfiable needs, hand off only the demonstrably unmet
  delta to the human, and provide an inventory escape flag for
  known-incomplete probing. Reference implementation:
  `roles/rustdesk-client/tasks/darwin.yml` in infrahub.

## 2026-07-26
* **Migration**: Migrated `## Citations` body sections to `sources` frontmatter with stable `id` attributes per OKF v0.2 §13.1.
* **Migration**: Migrated bundle from OKF v0.1 to OKF v0.2 — bumped `okf_version` in index.md. No `# Citations` sections or `timestamp` fields to migrate.

## 2026-07-17

* **Initialization**: Created the `infrastructure-networking-practices` knowledge bundle to consolidate infrastructure networking practices from three ADRs in infrahub.
* **Creation**: Authored 4 concept pages covering the networking stack.
  - [netbird-zero-trust-platform.md](netbird-zero-trust-platform.md) — NetBird over Headscale/Netmaker, cloud-hosted control plane
  - [multi-exit-node-architecture.md](multi-exit-node-architecture.md) — Direct/NordVPN/Tor exit nodes with Docker network isolation
  - [infrastructure-variable-consolidation.md](infrastructure-variable-consolidation.md) — Centralized topology variables with infra_ naming
  - [backup-connectivity-pattern.md](backup-connectivity-pattern.md) — SSH/mosh/Tailscale as backup to primary VPN
* **Creation**: Established [overview.md](overview.md) synthesis and [index.md](index.md) directory listing.
* **Note**: Concepts extracted from ADR-20250524001 (NetBird cloud control plane, 255 lines), ADR-20260625001 (multi-exit node architecture, 303 lines), and ADR-20260625001 (infrastructure consolidation, 122 lines) in infrahub.
