# Security groups are firewalls attached to resources. Each one lists who may
# connect IN and where the resource may connect OUT.
#
#   app  --(3306)-->  db
#
# The app and the database get separate groups, and the database only accepts
# connections whose source is the app group. Anything else in the VPC, or on
# the internet, is refused. The load balancer group is added in step 5.

locals {
  name = "${var.project}-${var.environment}"
}

resource "aws_security_group" "app" {
  name        = "${local.name}-app"
  description = "Hello Berlin API service (ECS Fargate)"
  vpc_id      = var.vpc_id

  tags = { Name = "${local.name}-app" }
}

# The service may call out anywhere: the database, AWS APIs (Secrets Manager,
# logs) and pulling its container image.
resource "aws_vpc_security_group_egress_rule" "app_all_out" {
  security_group_id = aws_security_group.app.id
  description       = "Allow all outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_security_group" "db" {
  name        = "${local.name}-db"
  description = "Hello Berlin MySQL database (RDS)"
  vpc_id      = var.vpc_id

  tags = { Name = "${local.name}-db" }
}

resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "MySQL from the API service only"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.app.id
}
