terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "depi-tfstate-1234"
    key            = "state-backend/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "depi-tf-locks"
    encrypt        = true
    kms_key_id     = "alias/depi-main"
  }
}

provider "aws" {
  region = "eu-north-1"
}

locals {
  bucket_name = "depi-tfstate-1234"
  table_name  = "depi-tf-locks"
  tags = {
    Project = "depi"
    Owner   = "M4"
  }
}

resource "aws_kms_key" "main" {
  description             = "depi main CMK (state, backups, redis)"
  enable_key_rotation     = true
  deletion_window_in_days = 7
  tags                    = local.tags
}

resource "aws_kms_alias" "main" {
  name          = "alias/depi-main"
  target_key_id = aws_kms_key.main.key_id
}

resource "aws_s3_bucket" "state" {
  bucket = local.bucket_name
  tags   = local.tags
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.main.arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_dynamodb_table" "locks" {
  name         = local.table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.main.arn
  }

  tags = local.tags
}

output "kms_key_arn" {
  value = aws_kms_key.main.arn
}
output "state_bucket" {
  value = aws_s3_bucket.state.id
}
output "lock_table" {
  value = aws_dynamodb_table.locks.name
}
