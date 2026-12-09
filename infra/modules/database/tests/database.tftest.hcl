# Offline unit tests with a fake AWS provider:  terraform test

mock_provider "aws" {
  mock_resource "aws_db_instance" {
    defaults = {
      master_user_secret = [{
        secret_arn    = "arn:aws:secretsmanager:eu-central-1:123456789012:secret:rds!db-test"
        secret_status = "active"
        kms_key_id    = "alias/aws/secretsmanager"
      }]
    }
  }
}

variables {
  project              = "hello-berlin"
  environment          = "test"
  private_subnet_ids   = ["subnet-aaa", "subnet-bbb"]
  db_security_group_id = "sg-12345678"
}

run "uses_the_smallest_mysql_instance" {
  command = plan

  assert {
    condition     = aws_db_instance.this.engine == "mysql" && aws_db_instance.this.instance_class == "db.t4g.micro"
    error_message = "Expected MySQL on db.t4g.micro."
  }
}

run "password_is_managed_by_secrets_manager" {
  command = plan

  assert {
    condition     = aws_db_instance.this.manage_master_user_password == true && aws_db_instance.this.password == null
    error_message = "The password must be generated and stored by AWS, never set in code."
  }
}

run "is_private_and_encrypted" {
  command = plan

  assert {
    condition     = aws_db_instance.this.publicly_accessible == false
    error_message = "The database must not be reachable from the internet."
  }

  assert {
    condition     = aws_db_instance.this.storage_encrypted == true
    error_message = "The database disk must be encrypted."
  }

  assert {
    condition     = aws_db_instance.this.vpc_security_group_ids == toset(["sg-12345678"])
    error_message = "The database must only use the given security group."
  }
}

run "is_protected_against_accidental_loss" {
  command = plan

  assert {
    condition     = aws_db_instance.this.deletion_protection && !aws_db_instance.this.skip_final_snapshot && aws_db_instance.this.backup_retention_period >= 7
    error_message = "Prod database needs deletion protection, a final snapshot and 7 days of backups."
  }
}

run "exposes_the_secret_for_the_service" {
  command = apply

  assert {
    condition     = output.master_user_secret_arn == "arn:aws:secretsmanager:eu-central-1:123456789012:secret:rds!db-test"
    error_message = "The secret ARN must be an output so the service can read it."
  }
}

run "rejects_a_single_subnet" {
  command = plan

  variables {
    private_subnet_ids = ["subnet-aaa"]
  }

  expect_failures = [var.private_subnet_ids]
}
