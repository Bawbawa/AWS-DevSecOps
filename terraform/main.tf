
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

locals {
  project_name = "LogiX"
  environment  = "dev"
  owner        = "M5-Terraform-Pipeline"
  aws_region   = "eu-north-1"
}

provider "aws" {
  region = local.aws_region

  default_tags {
    tags = {
      Project     = local.project_name
      Environment = local.environment
      Owner       = local.owner
      ManagedBy   = "Terraform"
    }
  }
}

output "project_configuration" {
  description = "LogiX Terraform pipeline configuration"

  value = {
    project     = local.project_name
    environment = local.environment
    owner       = local.owner
    region      = local.aws_region
  }
}

