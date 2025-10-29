#!/bin/sh
set -e

TEMPLATE="/etc/nginx/nginx.template"
OUT="/etc/nginx/nginx.conf"

# Read env (defaults)
: "${ACTIVE_POOL:=blue}"
: "${BLUE_UPSTREAM_PORT:=8081}"
: "${GREEN_UPSTREAM_PORT:=8081}"

# Build upstream block lines depending on ACTIVE_POOL
if [ "$ACTIVE_POOL" = "green" ]; then
  UPSTREAM_LINES="    server app_green:${GREEN_UPSTREAM_PORT} max_fails=1 fail_timeout=2s;\n    server app_blue:${BLUE_UPSTREAM_PORT} backup;"
else
  UPSTREAM_LINES="    server app_blue:${BLUE_UPSTREAM_PORT} max_fails=1 fail_timeout=2s;\n    server app_green:${GREEN_UPSTREAM_PORT} backup;"
fi

# If first arg is 'reload', regenerate config and reload nginx
if [ "$1" = "reload" ]; then
  if [ ! -f "$TEMPLATE" ]; then
    echo "ERROR: nginx template not found at $TEMPLATE" >&2
    exit 1
  fi
  awk -v lines="$UPSTREAM_LINES" '{
    if (index($0, "__UPSTREAM_SERVERS__") > 0) {
      print lines
    } else {
      print $0
    }
  }' "$TEMPLATE" > "$OUT"
  nginx -s reload
  exit $?
fi

# Normal startup path: generate config and run nginx in foreground
if [ -f "$TEMPLATE" ]; then
  awk -v lines="$UPSTREAM_LINES" '{
    if (index($0, "__UPSTREAM_SERVERS__") > 0) {
      print lines
    } else {
      print $0
    }
  }' "$TEMPLATE" > "$OUT"
else
  echo "ERROR: nginx template not found at $TEMPLATE" >&2
  exit 1
fi

chmod 644 "$OUT"
exec nginx -g 'daemon off;'

