# Unit tests for the VPC module. They run with a fake (mocked) AWS provider,
# so they need no AWS account and cost nothing:  terraform test

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
    }
  }
}

variables {
  project     = "hello-berlin"
  environment = "test"
}

run "creates_one_public_and_one_private_subnet_per_az" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "Expected 2 public and 2 private subnets."
  }
}

run "spreads_subnets_over_different_azs" {
  command = plan

  assert {
    condition     = length(distinct(aws_subnet.private[*].availability_zone)) == 2
    error_message = "Private subnets must be in different AZs (RDS requires it)."
  }
}

run "uses_expected_ip_ranges" {
  command = plan

  assert {
    condition     = aws_subnet.public[0].cidr_block == "10.0.0.0/24" && aws_subnet.private[0].cidr_block == "10.0.100.0/24"
    error_message = "Subnet IP ranges changed unexpectedly."
  }
}

run "only_public_route_table_reaches_internet" {
  # "apply" against the mock provider: nothing real is created.
  command = apply

  assert {
    condition     = aws_route.public_internet.destination_cidr_block == "0.0.0.0/0"
    error_message = "Public route table must route to the internet gateway."
  }

  assert {
    condition     = length(aws_route_table.private.route) == 0
    error_message = "Private route table must not have any routes out of the VPC."
  }

  assert {
    condition     = alltrue([for a in aws_route_table_association.private : a.route_table_id == aws_route_table.private.id])
    error_message = "Private subnets must use the private route table."
  }
}

run "rejects_a_single_az" {
  command = plan

  variables {
    az_count = 1
  }

  expect_failures = [var.az_count]
}
