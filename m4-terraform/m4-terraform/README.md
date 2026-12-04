# M4 Terraform (Network and Infrastructure)

Region: eu-north-1 (primary), eu-west-1 (DR). Remote state: S3 bucket depi-tfstate-1234, lock table depi-tf-locks, KMS alias/depi-main.

| Folder | What it builds | Status |
|---|---|---|
| state-backend | KMS key, S3 state bucket, DynamoDB lock table | Deployed |
| network | depi-vpc, 6 subnets, SG chain, S3 endpoint | Built, then destroyed (team decision) |
| backup-dr | Backup vaults (primary + DR), plan, role, DR KMS key | Deployed |

Run order: state-backend first (created with local state, then migrated with `terraform init -migrate-state`), then network and backup-dr.
