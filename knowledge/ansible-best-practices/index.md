---
okf_version: "0.2"
---

# Ansible Best Practices

A compounding knowledge base documenting practices for Ansible infrastructure
management — vault discipline, validation layering, OpenWrt wireless
deployment, variable wiring, and firewall integration. Each concept is sourced
from production incidents in the infrahub deployment, not theory.

## Concepts

* [Overview](overview.md) - Synthesis of the full Ansible practice set
* [vault-single-blob-hazard](vault-single-blob-hazard.md) - The encrypted vault is one blob git cannot merge — divergent copies clobber keys silently; guard with lineage-safe pre-edit refresh and canonical edit paths
* [validation-layering](validation-layering.md) - Static render checks at commit time, chained runtime validation post-deploy — each layer catches what the other cannot
* [openwrt-wireless-reload-degradation](openwrt-wireless-reload-degradation.md) - Wireless reloads on consumer-grade OpenWrt radios degrade BSS state; clean boots are reliable — validate beacons, don't trust UCI commits
* [variable-wiring-lint](variable-wiring-lint.md) - Forward and reverse variable lint: undefined refs, empty-default silent-noops, dead definitions, intentional override hooks
* [fw4-tailnet-input-chain](fw4-tailnet-input-chain.md) - Five stacked silent failures between a firewall include and a working tailnet input rule; assert TCP connects, not rule presence
* [tailscale-acl-dmz-semantics](tailscale-acl-dmz-semantics.md) - DMZ tags mean exposed-to-all but cannot-initiate — misfiled infrastructure loses outbound access invisibly
