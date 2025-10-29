#!/bin/bash
set -euo pipefail

# Load environment variables
if [ ! -f .env ]; then
  echo ".env not found!"
  exit 1
fi
# shellcheck disable=SC1091
source .env

echo "Current ACTIVE_POOL: '${ACTIVE_POOL:-}'"

if [ -z "${ACTIVE_POOL:-}" ]; then
  echo "ACTIVE_POOL is empty in .env — set it to 'blue' or 'green' and retry."
  exit 1
fi

if [ "$ACTIVE_POOL" = "blue" ]; then
  NEW_POOL="green"
else
  NEW_POOL="blue"
fi

echo "Switching ACTIVE_POOL from '$ACTIVE_POOL' -> '$NEW_POOL'"

# Replace ACTIVE_POOL in .env safely
sed -i -E "s/^ACTIVE_POOL=.*/ACTIVE_POOL=${NEW_POOL}/" .env

# Recreate stack
docker-compose down -v
docker-compose up -d --build

# Wait a short while for services to settle
sleep 4

# Verify Nginx responds
echo "Verifying public endpoint..."
curl -sS -D - http://localhost:8080/version | sed -n '1,12p' || echo "curl failed"
echo "Deployment switched to: ${NEW_POOL}"

