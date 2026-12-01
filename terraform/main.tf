
terraform {
  required_version = ">= 1.6.0"
}

locals {
  project_name = "LogiX"
  environment  = "dev"
  owner        = "M5-Terraform-Pipeline"
}

output "project_configuration" {
  description = "LogiX Terraform pipeline configuration"

  value = {
    project     = local.project_name
    environment = local.environment
    owner       = local.owner
  }
}
