#!/bin/bash
set -euo pipefail

if ! command -v docker > /dev/null; then
  apt-get update
  apt-get install -y docker.io docker-compose-v2
  systemctl enable --now docker
fi

mkdir -p /opt/r2e

if [ ! -f /opt/r2e/.env ]; then
  umask 077
  cat > /opt/r2e/.env <<EOF
DB_PASSWORD=$(openssl rand -hex 16)
JWT_SECRET=$(openssl rand -hex 32)
IMAGE_TAG=latest
EOF
fi

curl -fsS -H "Metadata-Flavor: Google" \
  "http://metadata.google.internal/computeMetadata/v1/instance/attributes/compose-yml" \
  -o /opt/r2e/docker-compose.yml