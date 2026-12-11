#!/bin/bash
set -e

# wait internet connection via NAT Instance ready
until curl -s --head --connect-timeout 3 https://aws.amazon.com > /dev/null; do
    echo "Waiting for NAT Instance to be ready..."
    sleep 5
done

# 1. Make Swap 2GB (so Odoo + Postgres are safe in 2GB RAM)
fallocate -l 2G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# 2. Install Docker & Git
dnf update -y
dnf install -y docker git
systemctl enable --now docker
usermod -aG docker ec2-user

# 3. Install Docker Compose v2 & Buildx plugin
mkdir -p /usr/local/lib/docker/cli-plugins

curl -SL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-$(uname -m)" \
    -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

ARCH=$(uname -m)
[ "$ARCH" = "x86_64" ] && BUILDX_ARCH="amd64" || BUILDX_ARCH="arm64"
curl -SL "https://github.com/docker/buildx/releases/download/v0.19.3/buildx-v0.19.3.linux-$BUILDX_ARCH" \
    -o /usr/local/lib/docker/cli-plugins/docker-buildx
chmod +x /usr/local/lib/docker/cli-plugins/docker-buildx

mkdir -p /opt/nginx/conf.d

tee /opt/nginx/conf.d/default.conf > /dev/null <<'EOF'
upstream odoo_backend {
    server ${app_server_ip}:8069;
}

server {
    listen 80;
    server_name _;

    # raise upload limit (important for uploading product images in Odoo)
    client_max_body_size 100M;

    # header is obliged because proxy_mode = True in odoo.conf
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header X-Forwarded-Host $host;

    # modul Odoo timeout is longer for Odoo module installation
    proxy_read_timeout 720s;
    proxy_connect_timeout 720s;
    proxy_send_timeout 720s;

    location / {
        proxy_pass http://odoo_backend;
        proxy_redirect off;
    }

    # Endpoint for Nginx Exporter (Monitoring)
    location /stub_status {
        stub_status;
        allow 127.0.0.1;
        allow 172.16.0.0/12;
        deny all;
    }
}
EOF

tee /opt/nginx/docker-compose.yml > /dev/null <<'EOF'
services:
  nginx:
    image: nginx:alpine
    container_name: nginx-proxy
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./conf.d:/etc/nginx/conf.d:ro
EOF
cd /opt/nginx
docker compose up -d