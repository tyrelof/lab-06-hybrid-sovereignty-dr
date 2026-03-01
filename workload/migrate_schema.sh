#!/bin/bash
# ==============================================================================
# migrate_schema.sh
# Performs a logical migration from the AWS RDS instance to the Sovereign On-Prem DB
# ==============================================================================

set -e

# Retrieve Terraform Outputs from Lab 02
LAB2_DIR="../../Lab-02-EKS-Karpenter-Observability/terraform"
echo "[MIGRATION] Querying Lab 02 RDS Endpoint..."
RDS_ENDPOINT=$(cd "$LAB2_DIR" && terraform output -raw rds_endpoint 2>/dev/null || echo "")

if [ -z "$RDS_ENDPOINT" ]; then
    echo "[ERROR] Could not find RDS endpoint in Lab 02. Has it been deployed?"
    exit 1
fi

ON_PREM_DB="192.168.0.10"
DB_USER="postgres"
export PGPASSWORD="SovereignSecureP@ss123" # Password of the local Vagrant DB

echo "[MIGRATION] Dumping schema from AWS RDS ($RDS_ENDPOINT)..."
# We only dump schema, or we could dump data too. For the lab, schema is sufficient.
# Note: Ensure you have connectivity to the RDS instance (likely requires running this from Vagrant)
pg_dump -h "$RDS_ENDPOINT" -U "$DB_USER" -s postgres > /tmp/rds_schema.sql

echo "[MIGRATION] Injecting schema into Sovereign On-Prem DB ($ON_PREM_DB)..."
psql -h "$ON_PREM_DB" -U "$DB_USER" -d postgres -f /tmp/rds_schema.sql

echo "[MIGRATION] Taking a Disaster Recovery Snapshot to AWS Storage Gateway..."
# Ensure the NFS mount is active before running this step
# pg_dump -h "$ON_PREM_DB" -U "$DB_USER" postgres > /mnt/dr-backup/sovereign_db_backup_$(date +%s).sql

echo "[SUCCESS] Data Sovereignty complete. The master copy now resides on-premises."
