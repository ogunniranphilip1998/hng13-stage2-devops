#!/bin/bash
set -euo pipefail

# Config
PUBLIC=http://localhost:8080
BLUE_DIRECT=http://localhost:8081
GREEN_DIRECT=http://localhost:8082

# Duration to poll after chaos (seconds)
DURATION=10

echo "1) Baseline check (should be blue)"
resp=$(curl -s -D - "$PUBLIC/version" -o /dev/null || true)
status=$(curl -s -o /dev/null -w "%{http_code}" "$PUBLIC/version" || echo "000")
echo "  HTTP status: $status"
hdr=$(curl -s -I "$PUBLIC/version" | grep -i 'X-App-Pool:' || true)
echo "  X-App-Pool header: $hdr"
if [ "$status" != "200" ]; then
  echo "Baseline failed: expected 200"
  exit 1
fi
if echo "$hdr" | grep -iq 'blue'; then
  echo "Baseline OK: blue active"
else
  echo "Baseline not blue — FAIL"
  exit 1
fi

# 2) Induce chaos on blue
echo "2) Starting chaos on Blue"
curl -s -X POST "$BLUE_DIRECT/chaos/start?mode=error" || true

echo "Pausing 1s to let Nginx detect..."
sleep 1

# 3) Poll public endpoint for DURATION seconds
echo "3) Polling $PUBLIC/version for $DURATION seconds..."
end=$((SECONDS + DURATION))
total=0
non200=0
green_count=0

while [ $SECONDS -lt $end ]; do
  total=$((total + 1))
  status=$(curl -s -o /dev/null -w "%{http_code}" "$PUBLIC/version" || echo "000")
  hdr=$(curl -s -I "$PUBLIC/version" | grep -i 'X-App-Pool:' || true)
  if [ "$status" != "200" ]; then
    non200=$((non200 + 1))
  else
    if echo "$hdr" | grep -iq 'green'; then
      green_count=$((green_count + 1))
    fi
  fi
  sleep 0.25
done

echo "Results: total=$total non200=$non200 green=$green_count"
pct_green=$(( 100 * green_count / ( total == 0 ? 1 : total ) ))

# Stop chaos
echo "Stopping chaos on Blue"
curl -s -X POST "$BLUE_DIRECT/chaos/stop" || true

# Evaluate pass criteria
if [ "$non200" -ne 0 ]; then
  echo "FAIL: non-200 responses seen during failover loop ($non200)"
  exit 1
fi

# We require ≥95% green responses
if [ "$green_count" -lt $(( total * 95 / 100 )) ]; then
  echo "FAIL: insufficient responses from green ($green_count/$total)"
  exit 1
fi

echo "PASS: Failover behavior satisfied (>=95% green, 0 non-200)."
exit 0

