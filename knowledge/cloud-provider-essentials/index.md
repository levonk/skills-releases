---
okf_version: "0.2"
type: KnowledgeBundle
title: Cloud Provider Essentials
description: Cloud provider best practices for AWS, Azure, GCP, and OCI — covering infrastructure patterns, cost optimization, security, networking, and IaC implementations with Pulumi and Terraform.
tags: [cloud, aws, azure, gcp, oci, infrastructure, best-practices, pulumi, terraform, iac]
date:
  created: "2026-07-18"
  knowledge-basis: "2026-12-04"
  last-used: "2026-12-04"
---

# Cloud Provider Essentials

This knowledge bundle documents best practices for major cloud providers —
AWS, Azure, GCP, and OCI — including infrastructure patterns, cost
optimization strategies, security guidance, networking configurations, and
Infrastructure as Code (IaC) implementations using Pulumi and Terraform.

## Concepts

| Concept | Provider | Description |
|---------|----------|-------------|
| [AWS Essentials](aws-essentials.md) | AWS | Well-Architected Framework pillars, VPC endpoints, cost optimization, security, tagging |
| [Cross-AZ Transfer Economics](cross-az-transfer-economics.md) | AWS | Complete-path cost modeling, S3 Wormhole case study, batching, latency, security, and failure isolation |
| [Azure Essentials](azure-essentials.md) | Azure | Storage, database, networking, compute, and security best practices |
| [GCP Essentials](gcp-essentials.md) | GCP | Cloud Storage, Cloud SQL, Firestore, VPC, Compute Engine best practices |
| [OCI Essentials](oci-essentials.md) | OCI | Object Storage, Autonomous Database, VCN, compute, and security best practices |
| [AWS Pulumi Patterns](aws-pulumi-patterns.md) | AWS | Pulumi (TypeScript) IaC implementations for AWS best practices |
| [AWS Terraform Patterns](aws-terraform-patterns.md) | AWS | Terraform (HCL) IaC implementations for AWS best practices |

## Overview

See [overview.md](overview.md) for a synthesis of the cloud provider landscape,
cross-provider patterns, and how these concepts fit together.

## Update Log

See [log.md](log.md) for the history of changes to this bundle.
