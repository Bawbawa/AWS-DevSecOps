terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "depi-tfstate-1234"
    key            = "backup-dr/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "depi-tf-locks"
    encrypt        = true
    kms_key_id     = "alias/depi-main"
  }
}

provider "aws" {
  region = "eu-north-1"
}

provider "aws" {
  alias  = "dr"
  region = "eu-west-1"
}

locals {
  tags = {
    Project = "depi"
    Owner   = "M4"
  }
}

resource "aws_kms_key" "dr" {
  provider                = aws.dr
  description             = "depi DR CMK (backup copies)"
  enable_key_rotation     = true
  deletion_window_in_days = 7
  tags                    = local.tags
}

resource "aws_kms_alias" "dr" {
  provider      = aws.dr
  name          = "alias/depi-dr"
  target_key_id = aws_kms_key.dr.key_id
}

data "aws_kms_alias" "main" {
  name = "alias/depi-main"
}

resource "aws_backup_vault" "primary" {
  name        = "depi-vault-primary"
  kms_key_arn = data.aws_kms_alias.main.target_key_arn
  tags        = local.tags
}

resource "aws_backup_vault" "dr" {
  provider    = aws.dr
  name        = "depi-vault-dr"
  kms_key_arn = aws_kms_key.dr.arn
  tags        = local.tags
}

resource "aws_backup_plan" "main" {
  name = "depi-backup-plan"

  rule {
    rule_name         = "daily"
    target_vault_name = aws_backup_vault.primary.name
    schedule          = "cron(0 2 * * ? *)"

    lifecycle {
      delete_after = 7
    }

    copy_action {
      destination_vault_arn = aws_backup_vault.dr.arn
      lifecycle {
        delete_after = 7
      }
    }
  }

  rule {
    rule_name         = "weekly"
    target_vault_name = aws_backup_vault.primary.name
    schedule          = "cron(0 3 ? * SUN *)"

    lifecycle {
      delete_after = 30
    }

    copy_action {
      destination_vault_arn = aws_backup_vault.dr.arn
      lifecycle {
        delete_after = 30
      }
    }
  }

  tags = local.tags
}

resource "aws_iam_role" "backup" {
  name = "depi-backup-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "backup.amazonaws.com" }
    }]
  })
  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_iam_role_policy_attachment" "restore" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForRestores"
}

resource "aws_backup_selection" "tagged" {
  name         = "depi-tagged-resources"
  plan_id      = aws_backup_plan.main.id
  iam_role_arn = aws_iam_role.backup.arn

  selection_tag {
    type  = "STRINGEQUALS"
    key   = "Backup"
    value = "true"
  }
}

output "primary_vault" {
  value = aws_backup_vault.primary.name
}
output "dr_vault_arn" {
  value = aws_backup_vault.dr.arn
}
output "backup_plan_id" {
  value = aws_backup_plan.main.id
}
