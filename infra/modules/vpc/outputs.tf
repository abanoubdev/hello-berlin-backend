output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "IP range of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Subnets for the load balancer and the ECS service."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Subnets for the database."
  value       = aws_subnet.private[*].id
}
