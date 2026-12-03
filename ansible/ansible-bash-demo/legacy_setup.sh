#!/usr/bin/env bash
# Legacy deployment script for demo-webapp
# Run this on a host to set up the application directory, config, and static page.

set -e

APP_NAME="demo-webapp"
APP_ENV="production"
APP_PORT="8080"
APP_DIR="/tmp/demo-webapp"

echo "Setting up $APP_NAME in $APP_DIR..."

# Create directory structure
mkdir -p "$APP_DIR/config"
mkdir -p "$APP_DIR/public"
mkdir -p "$APP_DIR/logs"

chmod 755 "$APP_DIR"
chmod 750 "$APP_DIR/config"
chmod 755 "$APP_DIR/public"

# Write main configuration file
cat <<EOF > "$APP_DIR/config/app.conf"
APP_NAME=$APP_NAME
APP_ENV=$APP_ENV
APP_PORT=$APP_PORT
LOG_DIR=$APP_DIR/logs
EOF

# Classic non-idempotent bug: appends on every run if config isn't rewritten cleanly
echo "FEATURE_HEALTHCHECK=true" >> "$APP_DIR/config/app.conf"
chmod 640 "$APP_DIR/config/app.conf"

# Deploy landing page
cat <<EOF > "$APP_DIR/public/index.html"
<!DOCTYPE html>
<html>
<head><title>$APP_NAME ($APP_ENV)</title></head>
<body>
  <h1>Welcome to $APP_NAME</h1>
  <p>Environment: $APP_ENV | Port: $APP_PORT</p>
</body>
</html>
EOF
chmod 644 "$APP_DIR/public/index.html"

# Simulate reloading the application service (runs unconditionally every time)
echo "Reloading $APP_NAME service..."
echo "reloaded at $(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$APP_DIR/logs/reload.log"

echo "Done!"
