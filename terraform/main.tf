
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  project_identity = "banks-assess-1"

  common_tags = {
    ProjectCode    = "banks-assess-1"
    ProjectOwner   = "Banks"
    AssessmentType = "Junior DevOps Engineer"
    DeploymentTool = "Terraform"
    Environment    = "Assessment"
  }
}



# --------------------------------------------------
# STARTUPTECH VPC
# --------------------------------------------------

resource "aws_vpc" "startuptech_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "startuptech-vpc"
  })
}



# --------------------------------------------------
# AVAILABILITY ZONES
# --------------------------------------------------

data "aws_availability_zones" "banks_assessment_zones" {
  state = "available"
}

locals {
  assessment_availability_zones = slice(
    data.aws_availability_zones.banks_assessment_zones.names,
    0,
    2
  )
}


# --------------------------------------------------
# PUBLIC SUBNETS
# --------------------------------------------------

resource "aws_subnet" "banks_public_subnets" {
  count = 2

  vpc_id                  = aws_vpc.startuptech_vpc.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = local.assessment_availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-public-subnet-${count.index + 1}"
    Tier = "Public"
  })
}



# --------------------------------------------------
# PRIVATE SUBNETS
# --------------------------------------------------

resource "aws_subnet" "banks_private_subnets" {
  count = 2

  vpc_id            = aws_vpc.startuptech_vpc.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = local.assessment_availability_zones[count.index]

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-private-subnet-${count.index + 1}"
    Tier = "Private"
  })
}



# --------------------------------------------------
# INTERNET GATEWAY
# --------------------------------------------------

resource "aws_internet_gateway" "banks_assessment_igw" {
  vpc_id = aws_vpc.startuptech_vpc.id

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-internet-gateway"
  })
}


# --------------------------------------------------
# PUBLIC ROUTE TABLE
# --------------------------------------------------

resource "aws_route_table" "banks_public_route_table" {
  vpc_id = aws_vpc.startuptech_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.banks_assessment_igw.id
  }

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-public-route-table"
  })
}

# Associate both public subnets with the public route table
resource "aws_route_table_association" "banks_public_route_associations" {
  count = 2

  subnet_id      = aws_subnet.banks_public_subnets[count.index].id
  route_table_id = aws_route_table.banks_public_route_table.id
}



# --------------------------------------------------
# NAT GATEWAY ELASTIC IP
# --------------------------------------------------

resource "aws_eip" "banks_assessment_nat_eip" {
  domain = "vpc"

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-nat-elastic-ip"
  })
}



# --------------------------------------------------
# NAT GATEWAY
# --------------------------------------------------

resource "aws_nat_gateway" "banks_assessment_nat" {
  allocation_id = aws_eip.banks_assessment_nat_eip.id
  subnet_id     = aws_subnet.banks_public_subnets[0].id

  depends_on = [
    aws_internet_gateway.banks_assessment_igw
  ]

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-nat-gateway"
  })
}



# --------------------------------------------------
# PRIVATE ROUTE TABLE
# --------------------------------------------------

resource "aws_route_table" "banks_private_route_table" {
  vpc_id = aws_vpc.startuptech_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.banks_assessment_nat.id
  }

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-private-route-table"
  })
}

# Associate both private subnets with the private route table
resource "aws_route_table_association" "banks_private_route_associations" {
  count = 2

  subnet_id      = aws_subnet.banks_private_subnets[count.index].id
  route_table_id = aws_route_table.banks_private_route_table.id
}



# --------------------------------------------------
# BASTION SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "banks_bastion_sg" {
  name        = "banks-assess-1-bastion-sg"
  description = "Restricts SSH access to the assessment administrator"
  vpc_id      = aws_vpc.startuptech_vpc.id

  ingress {
    description = "SSH access from the administrator IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_ip_cidr]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-bastion-sg"
  })
}



# --------------------------------------------------
# BACKEND SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "banks_backend_sg" {
  name        = "banks-assess-1-backend-sg"
  description = "Allows backend traffic only from ALB and Bastion"
  vpc_id      = aws_vpc.startuptech_vpc.id

  ingress {
    description     = "Backend API traffic from Application Load Balancer"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.banks_alb_sg.id]
  }

  ingress {
    description     = "SSH access from Bastion host only"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.banks_bastion_sg.id]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-backend-sg"
  })
}



# --------------------------------------------------
# APPLICATION LOAD BALANCER SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "banks_alb_sg" {
  name        = "banks-assess-1-alb-sg"
  description = "Allows public HTTP and HTTPS access to the ALB"
  vpc_id      = aws_vpc.startuptech_vpc.id

  ingress {
    description = "Public HTTP access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Public HTTPS access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic to backend targets"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-alb-sg"
  })
}



# --------------------------------------------------
# MONGODB SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "banks_mongodb_sg" {
  name        = "banks-assess-1-mongodb-sg"
  description = "Restricts MongoDB access to the backend server"
  vpc_id      = aws_vpc.startuptech_vpc.id

  ingress {
    description     = "MongoDB access from backend server only"
    from_port       = 27017
    to_port         = 27017
    protocol        = "tcp"
    security_groups = [aws_security_group.banks_backend_sg.id]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-mongodb-sg"
  })
}



# --------------------------------------------------
# BASTION ELASTIC IP
# --------------------------------------------------

resource "aws_eip" "banks_bastion_eip" {
  domain = "vpc"

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-bastion-elastic-ip"
  })
}

# Associate the Elastic IP with the Bastion instance
resource "aws_eip_association" "banks_bastion_eip_association" {
  allocation_id = aws_eip.banks_bastion_eip.id
  instance_id   = aws_instance.banks_bastion_host.id
}



# --------------------------------------------------
# EC2 KEY PAIR
# --------------------------------------------------

resource "aws_key_pair" "banks_assessment_key" {
  key_name = "banks-assess-1-key-v2"

  public_key = file("${pathexpand("~")}/banks-assess-1-key.pub")


  tags = merge(local.common_tags, {
    Name = "banks-assess-1-key"
  })
}



# --------------------------------------------------
# AMAZON LINUX 2 MACHINE IMAGE
# --------------------------------------------------

data "aws_ami" "banks_amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}



# --------------------------------------------------
# BASTION EC2 INSTANCE
# --------------------------------------------------

resource "aws_instance" "banks_bastion_host" {
  ami                         = "ami-014407b856f611787"
  instance_type               = var.bastion_instance_type
  subnet_id                   = aws_subnet.banks_public_subnets[0].id
  vpc_security_group_ids      = [aws_security_group.banks_bastion_sg.id]
  key_name                    = aws_key_pair.banks_assessment_key.key_name
  associate_public_ip_address = true

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-bastion"
    Role = "Bastion"
  })
}



# --------------------------------------------------
# BACKEND EC2 INSTANCE
# --------------------------------------------------

resource "aws_instance" "banks_backend_server" {
  ami                    = "ami-014407b856f611787"
  instance_type          = var.backend_instance_type
  subnet_id              = aws_subnet.banks_private_subnets[0].id
  vpc_security_group_ids = [aws_security_group.banks_backend_sg.id]
  key_name               = aws_key_pair.banks_assessment_key.key_name

  user_data = file("${path.module}/user_data/backend_setup.sh")

  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 8
  }

  depends_on = [
    aws_route_table_association.banks_private_route_associations
  ]

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-backend"
    Role = "Backend"
  })
}



# --------------------------------------------------
# BACKEND APPLICATION TARGET GROUP
# --------------------------------------------------

resource "aws_lb_target_group" "banks_backend_target_group" {
  name        = "banks-assess-1-backend-tg"
  port        = 8080
  protocol    = "HTTP"
  vpc_id      = aws_vpc.startuptech_vpc.id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/health"
    protocol            = "HTTP"
    port                = "traffic-port"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-backend-target-group"
  })
}

# Register the backend EC2 instance
resource "aws_lb_target_group_attachment" "banks_backend_target" {
  target_group_arn = aws_lb_target_group.banks_backend_target_group.arn
  target_id        = aws_instance.banks_backend_server.id
  port             = 8080
}



# --------------------------------------------------
# APPLICATION LOAD BALANCER
# --------------------------------------------------

resource "aws_lb" "banks_assessment_alb" {
  name               = "banks-assess-1-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.banks_alb_sg.id]

  subnets = [
    aws_subnet.banks_public_subnets[0].id,
    aws_subnet.banks_public_subnets[1].id
  ]

  enable_deletion_protection = false

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-alb"
  })
}



# --------------------------------------------------
# APPLICATION LOAD BALANCER HTTP LISTENER
# --------------------------------------------------

resource "aws_lb_listener" "banks_assessment_http_listener" {
  load_balancer_arn = aws_lb.banks_assessment_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.banks_backend_target_group.arn
  }
}




resource "aws_instance" "banks_mongodb_server" {
  ami                    = "ami-014407b856f611787"
  instance_type          = var.mongodb_instance_type
  subnet_id              = aws_subnet.banks_private_subnets[0].id
  vpc_security_group_ids = [aws_security_group.banks_mongodb_sg.id]
  key_name               = aws_key_pair.banks_assessment_key.key_name

  user_data = file("${path.module}/user_data/mongodb_setup.sh")

  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 12
  }

  depends_on = [
    aws_route_table_association.banks_private_route_associations
  ]

  tags = merge(local.common_tags, {
    Name = "banks-assess-1-mongodb"
    Role = "Database"
  })
}




