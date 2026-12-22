---
okf_version: "0.2"
---

# Ansible Best Practices — Change Log

## 2026-12-22

* **Update**: Expanded [vault-single-blob-hazard.md](vault-single-blob-hazard.md)
  with the pre-edit lineage refresh contract: fetch canonical `master`/`main`,
  stop on dirty or locally divergent vault blobs, permit file-scoped refresh
  only when the local vault blob is unchanged since the merge base, and never
  discard local vault content to force the refresh.

## 2026-11-28

* Initial bundle. Source: the OpenWrt Velop rollout saga (infrahub) — six
  production incidents distilled: vault union-merge clobber, lineage sweep
  stripping segmentation, fw4 five-layer silent failure, wireless reload
  degradation, tailnet DMZ mis-tag, iPad wedged supplicant misdiagnosed as
  network fault.
