#!/bin/bash
set -e

until curl -s --head --connect-timeout 3 https://aws.amazon.com > /dev/null; do
    echo "Menunggu NAT Instance siap..."
    sleep 5
done

# Install docker
dnf update -y
dnf install -y docker
systemctl enable  --now docker
usermod -aG docker ec2-user

#install Docker compose v2 plugin
mkdir -p /usr/local/lib/docker/cli-plugins
curl -SL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-$(uname -m)" \
    -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose