#!/bin/bash
set -euo pipefail

[ "$#" -eq 3 ] || { echo "usage: r2e-deploy <app> <tag> <utilisateur>"; exit 1; }
app="$1"; tag="$2"; actor="$3"

case "$app" in
  backend)  var=IMAGE_TAG;    svc=backend ;;
  frontend) var=FRONTEND_TAG; svc=frontend ;;
  *) echo "application inconnue"; exit 1 ;;
esac

[[ "$tag" =~ ^sha-[0-9a-f]{7}$ ]]      || { echo "tag invalide"; exit 1; }
[[ "$actor" =~ ^[A-Za-z0-9-]{1,39}$ ]] || { echo "utilisateur invalide"; exit 1; }

cd /opt/r2e
docker login ghcr.io -u "$actor" --password-stdin   # le jeton arrive par l'entrée standard
trap 'docker logout ghcr.io >/dev/null 2>&1 || true' EXIT

env "$var=$tag" docker compose pull "$svc"
sed -i "/^${var}=/d" .env
echo "${var}=${tag}" >> .env
docker compose up -d "$svc"