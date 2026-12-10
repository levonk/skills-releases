---
type: Practice
title: Cross-AZ Transfer Economics
description: Model complete data-path costs without sacrificing availability, using batching and S3-mediated transport only when latency, security, and operational constraints permit.
tags: [cloud, aws, networking, cost-optimization, reliability, s3, batching, latency]
sources:
  - id: s3-wormhole
    resource: https://www.daemonology.net/blog/2026-12-02-Launching-S3-Wormhole.html
    author: Colin Percival
    last_modified: "2026-12-02"
date:
  created: "2026-12-04"
  knowledge-basis: "2026-12-04"
  last-used: "2026-12-04"
---

# Cross-AZ Transfer Economics

## Preserve Failure Isolation Before Optimizing Cost

Keep the Availability Zone (AZ) boundaries required by the workload's recovery objectives.
Measure traffic before consolidating services into one AZ to avoid an unknown bill.
Multi-AZ placement reduces exposure to a single-zone failure; it does not guarantee application availability.

Inventory bytes by source, destination, AZ, Region, direction, and service.
Include replication, cache access, service-mesh hops, retries, and failover traffic.
Prefer reducing unnecessary bytes, compression, and AZ-local routing where these preserve replication and failover requirements.

**Avoid:** Treating reliability and cost as a binary choice, or making all traffic local by removing required redundancy.

## Compare Complete Paths, Not Isolated Transfer Prices

A longer path can have a lower bill because providers price services differently.
Evaluate that possibility against added latency, dependencies, and operating effort.
Do not assume that a private path, a free endpoint, or free transfer means free processing.

For a measurement interval, model:

```text
C_direct = sum(billable_GB_per_leg × rate_per_leg)
C_relay  = endpoint_compute + PUT_requests × PUT_unit_price
         + GET_requests × GET_unit_price + other_request_costs
         + storage + network_processing + remaining_transfer + operations
```

Convert per-1,000 request prices to per-request units before using the model.
Include both traffic directions, protocol overhead, retries, polling, cleanup, encryption-key requests, and idle endpoint capacity where applicable.
Use consistent GB/GiB units and regional, service-specific prices.
Calculate break-even volume with measured object sizes and endpoint utilization, not peak network capacity.

## Case Study: S3-Mediated Cross-AZ Transport

As of December 2, 2026, S3 Wormhole was an **unofficial, third-party private preview**, not an AWS service.
Its announcement uses humorous AWS-launch framing; do not infer AWS endorsement, support, compliance, or production maturity.

The described path is:

```text
workload in AZ A → relay in AZ A → same-Region S3
                → relay in AZ B → workload in AZ B
```

The source relay aggregates packets into objects; the destination retrieves those objects and reinjects traffic.
The design exploits free same-Region EC2–S3 transfer while paying for EC2 endpoints and S3 requests.
This illustrates pricing asymmetry, not a general replacement for VPC networking.

The author's dated example reports 10 Gbps TCP throughput over 128 parallel streams.
It compares approximately $90/hour of direct transfer against $5.92/hour for two relays and S3 requests, about 93% less.
The direct example assumes $0.01/GB at each end of a cross-AZ transfer, or $0.02/GB total for those bytes.
These are source-reported benchmark and pricing assumptions, not independently reproduced results or universal AWS rates.

### Route Through Gateway Endpoints

For this design, both relays must reach same-Region S3 through a **gateway VPC endpoint**.
Verify each relay subnet's route-table association and actual traffic path.
A route through a NAT gateway adds processing charges; the announcement's $0.045/GB example exceeds the direct transfer it replaces.
Do not substitute an interface endpoint without including its own pricing.
A cross-Region bucket introduces inter-Region transfer costs and invalidates this same-Region cost model.

See [AWS endpoint guidance](aws-essentials.md#vpc-endpoints-avoiding-unexpected-data-transfer-costs) for the underlying routing pattern.

## Batch Size Exchanges Request Cost for Latency

Amortize object requests across enough useful bytes to offset relay costs.
At low traffic rates, timeout-driven flushes produce small objects and high request cost per byte.
Longer aggregation waits improve filling but increase latency; burstiness matters as much as average throughput.

The announcement describes objects up to 16 MiB and an aggregation wait of at most 25 ms by default.
Under its pricing assumptions, requests alone exceed direct transfer costs below roughly 270 kB per object.
Filling 270 kB every 25 ms requires about 86.4 Mbps of useful traffic per aggregation stream.
That is a request-only threshold, not the total break-even point after compute and other costs.
Measure occupancy for each actual batching domain; unrelated streams may not share a batch.

**Avoid:** Applying those thresholds unchanged across Regions, object sizes, traffic shapes, or billing changes.

## Choose Workloads by Tail Latency, Not Throughput Alone

Consider a relay experiment for sustained bulk transfers that tolerate extra latency and jitter.
Prefer application-level object exchange for naturally asynchronous work when transparent packet transport is unnecessary.
Reject the path when measured latency or failure behavior violates the workload's service objectives.
Latency-sensitive RPCs and synchronous replication need particular scrutiny.

Benchmark p50/p95/p99 latency, jitter, useful throughput, loss, retransmissions, CPU, memory, and request rate.
Test both sparse and saturated traffic, not only many parallel benchmark streams.
The announcement reports much better throughput with TCP BBR than CUBIC on this high-latency path.
Evaluate congestion control and socket buffers in the target environment rather than copying tuning blindly.

## Reassess Security and Failure Semantics

Packet payloads become stored objects, even if only briefly.
Apply least-privilege access to dedicated buckets or prefixes, block public access, and require encryption in transit and at rest.
Review data residency, retention, audit access, and key-management requirements before carrying sensitive traffic.
Delivery-time deletion is not a compliance guarantee or protection against abandoned objects.
Use bounded retention and cleanup monitoring appropriate to the workload.

Middlebox routing changes security-group matching.
Security-group references do not authorize this forwarded traffic as they would a direct path.
Allow only required ports from the peer workload's private IP or narrowly scoped subnet CIDR, then verify the effective rules.
Do not broaden rules to the whole VPC merely to make connectivity work.

Treat the relay and S3 dependency as additional failure modes, not as transparent wiring.
Before adoption, test endpoint loss, AZ impairment, S3 errors, throttling, backlogs, and cleanup failures.
Establish ordering, duplicate handling, retry limits, backpressure, and restart behavior rather than assuming transport guarantees.
Define fail-open versus fail-closed routing explicitly; a direct fallback needs capacity and cost alarms.

## Adoption Gate

- Retain the required AZ failure isolation and document recovery objectives.
- Measure a baseline bill and representative traffic distributions.
- Verify same-Region gateway-endpoint routing for both relays.
- Demonstrate total savings at normal, idle, burst, and failover loads.
- Meet latency, security, retention, and failure-recovery requirements.
- Verify current preview access, support terms, and prices before depending on a third-party service.

Return to the [bundle overview](overview.md) for the wider cloud architecture context.
