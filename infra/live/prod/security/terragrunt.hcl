include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/modules//security"
}

dependency "vpc" {
  config_path = "../vpc"

  # Placeholder values so `plan` works before the VPC exists.
  mock_outputs                            = { vpc_id = "vpc-00000000" }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  vpc_id = dependency.vpc.outputs.vpc_id
}
