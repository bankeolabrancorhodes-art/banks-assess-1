
#!/bin/bash
set -euxo pipefail

# Record installation activity
exec > >(tee /var/log/banks-assess-1-mongodb-setup.log) 2>&1

echo "Starting Banks Assessment MongoDB server setup..."

# Update Amazon Linux 2
yum update -y

# Install Docker
amazon-linux-extras install docker -y

# Enable and start Docker
systemctl enable docker
systemctl start docker

# Create a persistent directory for MongoDB data
mkdir -p /var/lib/banks-assess-1-mongodb

# Start MongoDB 8.0 in a Docker container
docker run -d \
  --name banks-assess-1-mongodb \
  --restart unless-stopped \
  -p 27017:27017 \
  -v /var/lib/banks-assess-1-mongodb:/data/db \
  mongo:8.0

# Verify the container is running
docker ps

echo "Banks Assessment MongoDB server setup completed."
