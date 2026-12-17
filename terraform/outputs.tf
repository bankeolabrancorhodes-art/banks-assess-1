
# Network identification
output "assessment_vpc_id" {
  description = "ID of the StartupTech assessment VPC"
  value       = aws_vpc.startuptech_vpc.id
}

# Application Load Balancer endpoint
output "application_load_balancer_dns" {
  description = "DNS endpoint for accessing the deployed backend API"
  value       = aws_lb.banks_assessment_alb.dns_name
}

# Bastion access
output "bastion_public_ip" {
  description = "Public IP address used to access the Bastion host"
  value       = aws_eip.banks_bastion_eip.public_ip
}

# Private backend server
output "backend_private_ip" {
  description = "Private IP address of the backend EC2 instance"
  value       = aws_instance.banks_backend_server.private_ip
}


# Private MongoDB server
output "mongodb_private_ip" {
  description = "Private IP address of the MongoDB EC2 instance"
  value       = aws_instance.banks_mongodb_server.private_ip
}