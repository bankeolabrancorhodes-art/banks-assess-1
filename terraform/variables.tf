
# AWS deployment region
variable "aws_region" {
  description = "AWS region for the Banks assessment deployment"
  type        = string
  default     = "eu-west-1"
}

# EC2 instance sizing required by the assessment
variable "bastion_instance_type" {
  description = "Instance size for the public Bastion host"
  type        = string
  default     = "t3.micro"
}

variable "backend_instance_type" {
  description = "Instance size for the private backend server"
  type        = string
  default     = "t3.micro"
}

variable "mongodb_instance_type" {
  description = "Instance size for the private MongoDB server"
  type        = string
  default     = "t3.micro"
}

# Network configuration
variable "vpc_cidr" {
  description = "CIDR range for the assessment VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR ranges for the two public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR ranges for the two private subnets"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

# Administrator IP allowed to SSH into the Bastion host
variable "admin_ip_cidr" {
  description = "Your public IPv4 address in CIDR notation, for example 203.0.113.10/32"
  type        = string
}
