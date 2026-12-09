# Root Terragrunt config. Every unit under live/ includes this file, so the
# settings below (where state is stored, which AWS region, common tags) are
# written once and shared everywhere.

locals {
  env_vars    = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  environment = local.env_vars.locals.environment
  aws_region  = local.env_vars.locals.aws_region
  project     = "hello-berlin"
  account_id  = get_aws_account_id()
}

# Terraform remembers what it created in a "state" file. We keep it in an
# encrypted S3 bucket (Terragrunt offers to create the bucket on first run),
# with S3's built-in lock file so two runs can never change things at once.
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket       = "${local.project}-tfstate-${local.account_id}"
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.aws_region
    encrypt      = true
    use_lockfile = true
  }
}

# Writes the AWS provider block into every unit, with tags on every resource
# so the AWS bill and console show clearly what belongs to this project.
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "aws" {
      region = "${local.aws_region}"
      default_tags {
        tags = {
          Project     = "${local.project}"
          Environment = "${local.environment}"
          ManagedBy   = "terraform"
        }
      }
    }
  EOT
}

inputs = {
  project     = local.project
  environment = local.environment
}
