#!/bin/bash
set -euo pipefail

if ! command -v docker > /dev/null; then
  apt-get update
  apt-get install -y docker.io docker-compose-v2
  systemctl enable --now docker
fi

mkdir -p /opt/r2e

if [ ! -f /opt/r2e/.env ]; then
  (
    umask 077
    cat > /opt/r2e/.env <<EOF
    DB_PASSWORD=$(openssl rand -hex 16)
    JWT_SECRET=$(openssl rand -hex 32)
    IMAGE_TAG=latest
    FRONTEND_TAG=latest
EOF
  )
fi



curl -fsS -H "Metadata-Flavor: Google" \
  "http://metadata.google.internal/computeMetadata/v1/instance/attributes/compose-yml" \
  -o /opt/r2e/docker-compose.yml

md() { curl -fsS -H "Metadata-Flavor: Google" \
  "http://metadata.google.internal/computeMetadata/v1/instance/attributes/$1"; }

md deploy-script > /usr/local/bin/r2e-deploy
chown root:root /usr/local/bin/r2e-deploy
chmod 755 /usr/local/bin/r2e-deploy

md sudoers > /tmp/r2e-sudoers
if visudo -cf /tmp/r2e-sudoers; then
  install -m 440 -o root -g root /tmp/r2e-sudoers /etc/sudoers.d/r2e-deployers
else
  echo "fichier sudoers invalide : ignoré"
fi

md prometheus-yml > /opt/r2e/prometheus.yml
chmod 644 /opt/r2e/prometheus.yml

md rules-yml > /opt/r2e/rules.yml
chmod 644 /opt/r2e/rules.yml


grep -q '^GRAFANA_PASSWORD=' /opt/r2e/.env || \
  echo "GRAFANA_PASSWORD=$(openssl rand -hex 12)" >> /opt/r2e/.env

cd /opt/r2e && docker compose up -d prometheus grafana node-exporter blackbox