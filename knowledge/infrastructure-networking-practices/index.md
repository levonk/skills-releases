---
okf_version: "0.2"
---

# Infrastructure Networking Practices

A compounding knowledge base documenting practices for infrastructure networking
— zero-trust VPN platforms, multi-exit node architectures, infrastructure
variable consolidation, and network topology management. Each concept captures
specific architectural decisions sourced from real infrahub ADRs and operator directives.

## Concepts

* [Overview](overview.md) - Synthesis of the full infrastructure networking practice set
* [netbird-zero-trust-platform](netbird-zero-trust-platform.md) - NetBird as primary zero-trust networking platform over Headscale and Netmaker
* [multi-exit-node-architecture](multi-exit-node-architecture.md) - Three exit nodes: Direct, NordVPN, Tor for different privacy levels
* [infrastructure-variable-consolidation](infrastructure-variable-consolidation.md) - Centralized infrastructure topology variables with infra_ naming convention
* [backup-connectivity-pattern](backup-connectivity-pattern.md) - SSH, mosh, and Tailscale as backup connectivity alongside primary VPN
* [need-gated-handoff](need-gated-handoff.md) - Probe managed-host state per install requirement; automate satisfiable needs, open only the settings panes still missing a grant
* [tailscale-reauth-identity-loss](tailscale-reauth-identity-loss.md) - Interactive re-auth creates a new user-owned node that loses tags/ACL grants; diagnose via tailscale status, not firewalls
* [transient-write-storage-placement](transient-write-storage-placement.md) - Transient and write-heavy network-service paths belong on replaceable spinning-disk storage, never on non-replaceable integrated flash
