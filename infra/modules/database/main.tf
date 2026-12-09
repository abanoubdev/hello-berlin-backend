# The smallest RDS MySQL database, in the private subnets, with its admin
# password created and stored by AWS in Secrets Manager.
#
# Why "manage_master_user_password":
#   - Nobody (not you, not Terraform, not Git) ever sees or types the password.
#   - It is not written into Terraform's state file.
#   - AWS rotates it automatically every 7 days.
#   - The service will read it from Secrets Manager at start-up (step 4).

locals {
  name = "${var.project}-${var.environment}"
}

# Tells RDS which subnets it may use: our private ones, in two AZs.
resource "aws_db_subnet_group" "this" {
  name        = "${local.name}-db"
  description = "Private subnets for the Hello Berlin database"
  subnet_ids  = var.private_subnet_ids

  tags = { Name = "${local.name}-db" }
}

resource "aws_db_instance" "this" {
  identifier = "${local.name}-mysql"

  engine                     = "mysql"
  engine_version             = var.engine_version
  auto_minor_version_upgrade = true
  instance_class             = var.instance_class

  # Disk: encrypted, gp3 (cheapest SSD type), grows automatically if needed.
  storage_type          = "gp3"
  allocated_storage     = var.allocated_storage_gb
  max_allocated_storage = var.max_allocated_storage_gb
  storage_encrypted     = true

  db_name                     = var.database_name
  username                    = var.master_username
  manage_master_user_password = true

  # Network: private subnets only, reachable only through the db security group.
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.db_security_group_id]
  publicly_accessible    = false
  multi_az               = false # one copy keeps cost minimal; can be switched on later

  # Backups and safety nets.
  backup_retention_period   = var.backup_retention_days
  backup_window             = "01:00-02:00"         # UTC, quiet hours in Berlin and Cairo
  maintenance_window        = "sun:02:30-sun:03:30" # UTC
  copy_tags_to_snapshot     = true
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = false
  final_snapshot_identifier = "${local.name}-mysql-final"

  tags = { Name = "${local.name}-mysql" }
}
