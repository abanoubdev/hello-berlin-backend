# Settings for the "prod" environment. A "dev" environment later is just a
# copy of this folder with different values.
locals {
  environment = "prod"
  aws_region  = "eu-central-1" # Frankfurt
}
