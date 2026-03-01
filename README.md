# Lab 06: Hybrid Sovereignty & Disaster Recovery

Welcome to **Lab 06**, the culminating module of this portfolio. 

In this scenario, we address a common enterprise pivot: **Data Repatriation**. Suppose legal or compliance teams mandate that the "crown jewels" (the master database) must not reside continually in the public cloud. 

This lab reverses the data gravity from Lab 02. We migrate the database out of AWS RDS and back On-Premises into a Sovereign Data Tier, while ensuring AWS compute (EKS/FastAPI) can still securely access it, and leveraging AWS Storage Gateway to provide automated offsite Disaster Recovery (DR) backups.

## 📌 Architecture Diagram

```mermaid
graph TD
  subgraph On-Premises Sovereignty
    A[Sovereign DB Node<br/>Docker: PostgreSQL 16<br/>192.168.0.10] 
  end

  subgraph Cisco Edge
    B[Catalyst 8000V<br/>ZBPF: Permit Inbound EKS to 5432]
  end

  subgraph AWS Compute & DR
    C(Virtual Private Gateway)
    D[EKS FastAPI Pods<br/>Stateless Compute]
    E[Storage Gateway<br/>NFS File Share]
    F[(AWS S3 Bucket<br/>DR Cold Storage)]
  end

  D -->|SQL Queries over VPN| C
  C <==>|IPsec BGP Tunnel| B
  B --> A
  
  A ..->|Nightly NFS Backup| E
  E -->|Async Sync| F
```

## 🧠 The Business Case

1. **Compliance & Sovereignty**: Sensitive data remains physically and legally on-premises, satisfying strict GDPR/CCPA or organizational mandates.
2. **Cloud Agility**: The stateless application tier (FastAPI via EKS) remains in AWS, continuing to benefit from Karpenter's dynamic spot scaling and global edge delivery. Compute is elastic; data is sovereign.
3. **Disaster Recovery (DR)**: By mounting an AWS Storage Gateway via NFS on the Sovereign DB node, nightly `pg_dump` snapshots are seamlessly shipped into immutable S3 buckets. If the on-prem data center burns down, the data is safe in AWS and can be immediately restored into RDS.

## 🛠️ Components & Technologies
- **Docker Compose / Vagrant**: Provisoned a localized PostgreSQL instance, mimicking an isolated data vault.
- **Cisco ZBPF Inbound Rules**: Explicitly reversed the security posture from Lab 04 to allow traffic from the `OUTSIDE` (AWS EKS pods) to ingress into the `INSIDE` (Sovereign DB).
- **AWS Storage Gateway (File Gateway)**: Provides a localized NFS endpoint that natively bridges on-prem traditional storage arrays into infinitely scalable AWS S3 backend buckets.
- **Python Network Telemetry (`net_perf_test.py`)**: A custom engineering script demonstrating TCP socket connections to monitor latency and raw throughput limits inherently introduced by deploying databases across a hybrid WAN link.

## 🗂️ Deployment Guide
1. **Provision Sovereign DB**: Navigate to `workload/` and `vagrant up`.
2. **Migrate Schema**: Run `sh scripts/migrate_schema.sh` to rip the table structure from the Lab 02 RDS instance to the new local PostgreSQL container.
3. **Update Firewalls**: Log into the Cisco C8000V and paste the contents of `scripts/cisco_zbpf_update.txt` to permit inbound queries.
4. **Deploy DR Pipeline**: Run `terraform apply` in the `terraform/` directory to construct the S3 bucket and IAM roles necessary for the Storage Gateway.
5. **Simulate Stress**: Run `python scripts/net_perf_test.py --host 192.168.0.10 --port 5432` from an AWS EC2 instance to prove connectivity and benchmark the IPsec tunnel's TCP performance.
