
#!/bin/bash
set -euxo pipefail

# Record installation activity
exec > >(tee /var/log/banks-assess-1-backend-setup.log) 2>&1

echo "Starting Banks Assessment backend server setup..."

# Update Amazon Linux 2
yum update -y

# Install required utilities
yum install -y git curl

# Install Docker
amazon-linux-extras install docker -y

# Enable and start Docker
systemctl enable docker
systemctl start docker

# Allow the EC2 default user to run Docker
usermod -aG docker ec2-user

# Install Docker Compose v2
mkdir -p /usr/local/lib/docker/cli-plugins

curl -SL \
  "https://github.com/docker/compose/releases/download/v2.24.7/docker-compose-linux-x86_64" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose

chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Verify installations
docker --version
docker compose version

echo "Banks Assessment backend server setup completed."
