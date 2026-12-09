# Offline unit tests with a fake AWS provider:  terraform test

mock_provider "aws" {}

variables {
  project     = "hello-berlin"
  environment = "test"
  vpc_id      = "vpc-12345678"
}

run "database_only_accepts_mysql_from_the_app" {
  command = apply

  assert {
    condition     = aws_vpc_security_group_ingress_rule.db_from_app.referenced_security_group_id == aws_security_group.app.id
    error_message = "The database must only accept traffic from the app security group."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.db_from_app.from_port == 3306 && aws_vpc_security_group_ingress_rule.db_from_app.to_port == 3306
    error_message = "The database must only open the MySQL port."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.db_from_app.cidr_ipv4 == null
    error_message = "The database must not accept traffic from an IP range."
  }
}

run "app_and_database_use_separate_groups" {
  command = plan

  assert {
    condition     = aws_security_group.app.name != aws_security_group.db.name
    error_message = "App and database need separate security groups."
  }
}
