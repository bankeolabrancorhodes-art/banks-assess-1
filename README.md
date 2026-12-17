# Backend Deployment Assessment

## Project
Infrastructure deployment for the MuchToDo Go REST API using Terraform, AWS EC2, Docker, Docker Compose and MongoDB.

## Architecture
- AWS region: eu-west-1
- VPC: 10.0.0.0/16
- Bastion public IP: 108.128.96.51
- Backend private IP: 10.0.11.43
- MongoDB private IP: 10.0.11.60
- Application Load Balancer: banks-assess-1-alb-1666701042.eu-west-1.elb.amazonaws.com

## Repository Structure
- `terraform/` - Infrastructure as Code and EC2 user-data scripts.
- `cmd/` and `internal/` - Go application source.
- `Dockerfile` - Multi-stage backend image build.
- `docker-compose.yml` - Backend and MongoDB services.
- `evidence/` - Assessment screenshots.

## Prerequisites
- AWS CLI configured with suitable permissions.
- Terraform installed.
- Docker and Docker Compose installed.
- SSH key pair for EC2 access.

## Provision Infrastructure
```bash
cd terraform
terraform init
terraform validate
terraform plan
terraform apply
>>
>> Use `terraform.tfvars.example` as a reference and create your own `terraform.tfvars`. Never commit secrets.
>>
>> ## Build and Run
>> Create a local `.env` from `.env.example`, set the required values, then run:
>> ```bash
>> docker compose build
>> docker compose up -d
>> docker compose ps
>> docker compose logs -f backend
>> ```
>>
>> ## Deployment Status
>> AWS infrastructure was provisioned. SSH access to the backend instance was established, and MongoDB network connectivity was checked. Final application health and ALB response verification remain outstanding.
>>
>> ## Cleanup
>> ```bash
>> cd terraform
>> terraform destroy
>> ```
>> Review resources before confirming destruction.
>>
>> ## Security
>> Never commit `.env`, `terraform.tfvars`, Terraform state files, private keys, or AWS credentials.
