---
okf_version: "0.2"
---

# Tailscale ACL DMZ Semantics

A `dmz` tag in a Tailscale ACL is not a network location, it's a
directionality contract: **everyone can initiate to DMZ hosts, but DMZ hosts
cannot initiate anywhere** — not even to their own subnet siblings or
infrastructure services. It's for boxes whose compromise is assumed.

## The incident

OpenWrt APs were filed under the DMZ tag as "untrusted network devices."
Everything inbound worked — SSH to them, LuCI, validation playbooks green.
But the routers couldn't initiate outbound tailnet connections: no
tailnet-served DNS resolution paths, no outbound updates through tailnet
infrastructure. The failure is invisible from the outside because all
verification is inbound-direction.

## The practice

- Infra that needs to originate connections (DNS upstreams, update checks,
  mesh control traffic, NTP) is **infrastructure**, not DMZ — tag it as such
  even if it's low-trust.
- DMZ is only for devices that purely *serve* and never need to originate:
  cameras, IoT endpoints.
- When a host shows "inbound works, outbound nothing" on a tailnet, check
  ACL directionality before touching firewalls — the tailnet ACL evaluates
  before any local firewall rule.
- Diagnose tailnet identity issues via `tailscale status` and ACL tags, not
  network-layer firewalls (see also: interactive re-auth creates a new
  user-owned node that loses its tags and ACL grants entirely).
