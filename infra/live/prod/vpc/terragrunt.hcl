include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/modules//vpc"
}

inputs = {
  cidr_block = "10.0.0.0/16"
  az_count   = 2 # RDS requires subnets in at least two availability zones
}
