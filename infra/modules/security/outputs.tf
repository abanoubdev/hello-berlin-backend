output "app_security_group_id" {
  description = "Attach to the API service."
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "Attach to the database."
  value       = aws_security_group.db.id
}
