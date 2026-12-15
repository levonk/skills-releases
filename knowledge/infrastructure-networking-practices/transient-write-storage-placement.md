---
type: Practice
title: Transient Write Storage Placement
description: Place transient and write-heavy local network-service data on replaceable spinning-disk storage. Do not use non-replaceable integrated flash for scratch, cache, spool, staging, or high-churn service paths.
tags: [infrastructure, storage, networking, transient-data, flash-wear, spinning-disk, homelab, service-placement]
date:
  created: "2026-12-15"
  knowledge-basis: "2026-12-15"
  last-used: "2026-12-15"
sources:
  - id: operator-directive-20261215-storage-placement
    resource: operator storage-placement directive 2026-12-15
    title: operator storage-placement directive
---

# Transient Write Storage Placement

## Failure Mode

A local network service uses convenient default paths. Examples are `/tmp`,
`/var/tmp`, `/var/lib/docker`, a home-directory bind mount, or an application
default. On a machine whose flash storage is soldered or otherwise not
reasonably replaceable, repeated service writes consume finite program/erase
endurance. When the flash wears out, the machine is effectively lost even when
its CPU, memory, network, and enclosure are still healthy.

The damage is usually silent. Caches, upload and download staging, transcoding
scratch, container layers, queues, logs, databases, compaction, and write-ahead
logs can produce far more device writes than the service's logical data size
suggests.

## Practice

Place service data by **write churn and storage replaceability**. Do not place
it by path convenience or machine availability.

### Placement Rules

| Data class | Examples | Preferred placement | Non-replaceable integrated flash |
|------------|----------|---------------------|----------------------------------|
| Low-churn system data | OS, installed applications, small configuration files, secrets, service definitions | Integrated flash is acceptable | Acceptable |
| Small memory-backed scratch | Temporary files that may vanish on reboot and fit within RAM budget | Sized `tmpfs` mount | Not applicable, does not touch flash |
| Transient service data | cache, spool, scratch, upload/download staging, transcode workspace, temporary extraction, package/build cache | Attached replaceable spinning disk | **Never** |
| High-churn service state | logs, queues, database files and WAL, container image layers, frequently rewritten indexes, backup staging | Attached replaceable spinning disk | **Never** |
| Read-mostly service assets | static media, immutable release artifacts, reference datasets | Either spinning disk or replaceable flash | Acceptable only when writes are rare and deliberate |

Default to spinning disks for write-heavy local network-service paths even when
a solid-state device is replaceable. Use flash for those paths only as a
documented exception. The exception needs an endurance budget, monitoring, a
replacement plan, and a reason spinning disk is unsuitable.

### Host Eligibility

- Prefer service hosts whose bulk storage is replaceable spinning disk.
- For write-heavy network-service roles, strongly prefer hosts that do not
  contain non-replaceable integrated flash at all.
- If a host has non-replaceable integrated flash, restrict that flash to the
  OS, applications, configuration, and other low-churn data. It must not back
  transient or high-churn network-service paths.
- Do not treat large integrated flash capacity as permission to use it for
  scratch. Capacity is not endurance. Non-replaceability turns wear into
  whole-machine mortality.
- Very old end-of-life machines may be treated as sacrificial exceptions,
  especially when their service paths are on attached spinning disks. Make the
  sacrifice explicit, keep expectations low, and maintain a replacement plan.

## Implementation Checklist

1. **Inventory write paths per service.** Include caches, spool directories,
   scratch directories, upload/download staging, logs, queues, databases,
   write-ahead logs, container storage, package caches, build caches, and media
   transcoding workspaces.
2. **Classify each path.** Use low-churn system data, memory-safe ephemeral
   data, transient service data, high-churn service state, or read-mostly
   assets.
3. **Bind transient and high-churn paths explicitly.** Configure service data
   directories, container volumes, and application settings to mounts on
   replaceable spinning-disk storage. Do not rely on defaults.
4. **Verify the real backing device.** Use `df`, `findmnt`, `mount`, or the
   platform equivalent from inside the service or container context. A path
   that looks correct can still resolve to the boot disk.
5. **Represent the paths as infrastructure variables.** Keep the storage
   topology in the consolidated variable layer so service placement is visible,
   reviewable, and repeatable. See
   [Infrastructure Variable Consolidation](infrastructure-variable-consolidation.md).
6. **Monitor wear and failure.** Track device writes, SMART and medium errors,
   latency, filesystem errors, and replacement status. Alert before the device
   reaches end of life.
7. **Test replacement and restore.** Treat spinning disks as consumables. Keep
   the replacement procedure and service-data restore path rehearsed.

## Anti-Patterns

- Assuming `/tmp` or `/var/tmp` is harmless. On many systems it is part of the
  boot filesystem.
- Using `tmpfs` without a size limit or memory budget.
- Bind-mounting service scratch into a home directory on integrated flash.
- Letting container runtimes use their default storage directory on the boot
  disk for write-heavy services.
- Counting only logical payload size and ignoring write amplification from
  compaction, replication, indexing, logging, retries, or temporary copies.
- Assigning a write-heavy network service to a machine merely because it is
  idle, when its storage is non-replaceable integrated flash.

## Scope

This rule is an operator policy for local network services and
operator-controlled hosts. In this policy, integrated flash means soldered or
otherwise non-replaceable solid-state storage. The policy chooses machine
preservation and storage replaceability over benchmark performance. It is not a
claim that spinning disks are always faster or more reliable.

Managed cloud disks are already replaceable abstractions. The same
classification is still useful there for cost, performance, snapshots, and
lifecycle design.

## Related Concepts

- [Infrastructure Variable Consolidation](infrastructure-variable-consolidation.md): centralizes the storage paths that must encode this placement policy
- [Backup Connectivity Pattern](backup-connectivity-pattern.md): replacement and recovery planning assumes services remain reachable when primary access fails
