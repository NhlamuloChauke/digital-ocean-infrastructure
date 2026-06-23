#!/bin/bash
# =============================================================================
# FRONTEND server bootstrap — ${service_name}  (stack: ${stack})
# Installs: Node.js 20 + Angular CLI + Docker + Docker Compose + nginx
# Runs once on first boot via cloud-init. Does NOT deploy application code.
# =============================================================================
set -euo pipefail
exec > >(tee -a /var/log/bootstrap.log) 2>&1

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

log "=== Bootstrap started: ${service_name} [frontend / ${stack}] ==="

# ── Hostname ──────────────────────────────────────────────────────────────────
hostnamectl set-hostname ${service_name}
echo "127.0.1.1 ${service_name}" >> /etc/hosts
log "Hostname set to ${service_name}"

# ── System update ─────────────────────────────────────────────────────────────
log "Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get upgrade -y -o Dpkg::Options::="--force-confnew"
apt-get install -y \
  curl wget git unzip jq \
  ca-certificates gnupg lsb-release \
  software-properties-common \
  apt-transport-https \
  htop ufw fail2ban \
  nginx

# ── Docker + Docker Compose ───────────────────────────────────────────────────
log "Installing Docker..."
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable docker
systemctl start docker
log "Docker $(docker --version) ready."
log "Docker Compose $(docker compose version) ready."

# ── Node.js 20 LTS ────────────────────────────────────────────────────────────
log "Installing Node.js 20 LTS..."
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs
log "Node $(node --version) | npm $(npm --version)"

# ── Angular CLI ───────────────────────────────────────────────────────────────
%{ if stack == "angular" ~}
log "Installing Angular CLI..."
npm install -g @angular/cli@latest --quiet
log "Angular CLI $(ng version 2>/dev/null | grep 'Angular CLI' | awk '{print $3}') installed."
%{ endif ~}

# ── nginx — serves the built Angular app as static files ─────────────────────
log "Configuring nginx..."

# Default nginx site: serve /var/www/${service_name}/dist on port 80
# Angular app goes here when deployed
mkdir -p /var/www/${service_name}/dist

cat > /etc/nginx/sites-available/${service_name} << 'NGINX_EOF'
server {
    listen 80;
    server_name _;

    root /var/www/${service_name}/dist;
    index index.html;

    # Required for Angular routing (HTML5 history API)
    location / {
        try_files $uri $uri/ /index.html;
    }

    # Proxy API calls to the backend (update the upstream URL after provisioning)
    # location /api/ {
    #     proxy_pass http://<backend-private-ip>:<port>/;
    #     proxy_set_header Host $host;
    #     proxy_set_header X-Real-IP $remote_addr;
    # }

    # Cache static assets aggressively
    location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    gzip on;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml;
    gzip_min_length 1000;
}
NGINX_EOF

# Remove default nginx site and enable ours
rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/${service_name} /etc/nginx/sites-enabled/${service_name}
nginx -t && systemctl reload nginx
systemctl enable nginx
log "nginx configured and running."

# ── Application config directory ──────────────────────────────────────────────
log "Creating config directory /etc/app/${service_name} ..."
mkdir -p /etc/app/${service_name}
chmod 700 /etc/app/${service_name}

# Write environment config placeholder for the Angular build environment
cat > /etc/app/${service_name}/environment.env << 'ENV_EOF'
# Frontend runtime environment variables
# These should be baked into the Angular build at deploy time.
# Update and re-deploy when API URLs change.
%{ for port in ports ~}
APP_PORT=${port}
%{ endfor ~}
ENV_EOF
chmod 640 /etc/app/${service_name}/environment.env
log "Frontend env config → /etc/app/${service_name}/environment.env"

# ── UFW Firewall ──────────────────────────────────────────────────────────────
log "Configuring UFW..."
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp  comment "SSH"
ufw allow 80/tcp  comment "HTTP"
ufw allow 443/tcp comment "HTTPS"
%{ for port in ports ~}
ufw allow ${port}/tcp comment "${service_name}"
%{ endfor ~}
ufw --force enable
log "UFW enabled. $(ufw status | grep -c ALLOW) rules active."

# ── fail2ban ──────────────────────────────────────────────────────────────────
systemctl enable fail2ban
systemctl start fail2ban

# ── Log rotation ──────────────────────────────────────────────────────────────
cat > /etc/logrotate.d/${service_name}-bootstrap << 'LOGROTATE_EOF'
/var/log/bootstrap.log {
  weekly
  rotate 4
  compress
  missingok
  notifempty
}
LOGROTATE_EOF

# ── Done ──────────────────────────────────────────────────────────────────────
log "=== Bootstrap complete: ${service_name} ==="
log "  SSH:    ssh root@${service_name}  (after updating ~/.ssh/config)"
log "  nginx:  serving from /var/www/${service_name}/dist"
log "  Config: /etc/app/${service_name}/"
log "  Log:    /var/log/bootstrap.log"
echo "${service_name} ready at $(date)" > /var/lib/cloud/frontend-ready
