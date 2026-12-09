include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/modules//database"
}

dependency "vpc" {
  config_path = "../vpc"

  mock_outputs                            = { private_subnet_ids = ["subnet-00000000", "subnet-11111111"] }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

dependency "security" {
  config_path = "../security"

  mock_outputs                            = { db_security_group_id = "sg-00000000" }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  private_subnet_ids   = dependency.vpc.outputs.private_subnet_ids
  db_security_group_id = dependency.security.outputs.db_security_group_id

  # Smallest setup. Defaults live in modules/database/variables.tf.
  instance_class = "db.t4g.micro"
}
