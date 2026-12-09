output "endpoint" {
  description = "Hostname the service connects to."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Port the database listens on."
  value       = aws_db_instance.this.port
}

output "database_name" {
  description = "Database (schema) name inside MySQL."
  value       = aws_db_instance.this.db_name
}

output "master_user_secret_arn" {
  description = "Secrets Manager secret holding the admin username and password."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}
