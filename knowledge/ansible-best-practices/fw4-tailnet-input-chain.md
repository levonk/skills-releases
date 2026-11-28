---
okf_version: "0.2"
---

# fw4 Tailnet Input Chain — Five Silent Failures

Getting a tailnet input firewall rule working on OpenWrt/fw4 required peeling
five stacked failure layers, each silent — no error at any layer, the rule
just doesn't exist:

1. **UCI firewall zones are netifd-only** — a `config zone` in
   `/etc/config/firewall` does not create nftables rules for interfaces the
   zone doesn't cover. The tailnet interface isn't a netifd device, so the
   zone silently produces nothing.
2. **fw4 include types** — an include declared as the wrong type (e.g.
   `script` vs `nftables`) is loaded at the wrong phase or not at all.
3. **`fw4_compatible` flag** — without it, include processing differs again.
4. **nft comment syntax** — a syntax error in one line of an nftables include
   file can invalidate the file's application without a surfaced error.
5. **Zone accept rules re-test `iifname`** — accepting in a zone chain does
   not end evaluation the way iptables intuition suggests.

## The practice

**Never verify firewall rules by rule presence.** `nft list ruleset | grep`
showing the rule proves nothing about traffic flow — the chain may never be
evaluated. Assert the behavioral outcome: an actual TCP connect through the
path (e.g. `ssh` or a socket connect to the service port from a tailnet
peer). The rule existing is a hypothesis; the connect succeeding is the
test.

When debugging: verify each layer of the chain independently — include file
loaded? table exists? chain exists? rule in chain? counter incrementing?
connect succeeds? Each is a separate silent failure point.
