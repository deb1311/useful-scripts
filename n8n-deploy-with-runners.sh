#!/bin/bash
# n8n Deployment Script with External Task Runners
# This script deploys n8n with working external task runners for Code nodes
# 
# Prerequisites:
# - Docker installed
# - Docker network 'n8n-network' exists
# - Docker volume 'n8n_data' exists (or will be created)
#
# Usage: ./n8n-deploy-with-runners.sh

set -e

# Configuration - EDIT THESE VALUES
RUNNER_TOKEN="${RUNNER_TOKEN:-n8n-runner-secret-2024-secure}"
N8N_DOMAIN="${N8N_DOMAIN:-n8n.example.com}"
N8N_BASIC_AUTH_USER="${N8N_BASIC_AUTH_USER:-admin}"
N8N_BASIC_AUTH_PASSWORD="${N8N_BASIC_AUTH_PASSWORD:-your_secure_password}"
TIMEZONE="${TIMEZONE:-Asia/Kolkata}"
DOCKER_NETWORK="${DOCKER_NETWORK:-n8n-network}"

echo "=== n8n Deployment with External Task Runners ==="
echo "Domain: $N8N_DOMAIN"
echo "Network: $DOCKER_NETWORK"
echo ""

# Stop and remove existing containers
echo "Stopping existing containers..."
sudo docker stop n8n n8n-runners 2>/dev/null || true
sudo docker rm n8n n8n-runners 2>/dev/null || true

# Ensure network exists
sudo docker network create $DOCKER_NETWORK 2>/dev/null || true

# Start n8n main container
echo "Starting n8n..."
sudo docker run -d \
  --name n8n \
  --network $DOCKER_NETWORK \
  --restart unless-stopped \
  -p 5678:5678 \
  -p 5679:5679 \
  -e N8N_RUNNERS_ENABLED=true \
  -e N8N_RUNNERS_MODE=external \
  -e N8N_RUNNERS_AUTH_TOKEN="$RUNNER_TOKEN" \
  -e N8N_RUNNERS_BROKER_LISTEN_ADDRESS=0.0.0.0 \
  -e WEBHOOK_URL="https://$N8N_DOMAIN/" \
  -e N8N_HOST="$N8N_DOMAIN" \
  -e N8N_PROTOCOL=https \
  -e N8N_BASIC_AUTH_ACTIVE=true \
  -e N8N_BASIC_AUTH_USER="$N8N_BASIC_AUTH_USER" \
  -e N8N_BASIC_AUTH_PASSWORD="$N8N_BASIC_AUTH_PASSWORD" \
  -e GENERIC_TIMEZONE="$TIMEZONE" \
  --cpus="2" \
  --memory="2g" \
  -v n8n_data:/home/node/.n8n \
  n8nio/n8n:latest

# Wait for n8n broker to be ready (CRITICAL!)
echo "Waiting for n8n Task Broker to be ready..."
for i in {1..60}; do
  if sudo docker exec n8n wget -q -O /dev/null http://localhost:5679 2>/dev/null; then
    echo "Task Broker is ready!"
    break
  fi
  if [ $i -eq 60 ]; then
    echo "ERROR: Task Broker failed to start after 120 seconds"
    exit 1
  fi
  echo "Waiting... ($i/60)"
  sleep 2
done

# Start runners sidecar container
echo "Starting task runners..."
sudo docker run -d \
  --name n8n-runners \
  --network $DOCKER_NETWORK \
  --restart unless-stopped \
  -e N8N_RUNNERS_AUTH_TOKEN="$RUNNER_TOKEN" \
  -e N8N_RUNNERS_TASK_BROKER_URI=http://n8n:5679 \
  -e N8N_RUNNERS_AUTO_SHUTDOWN_TIMEOUT=0 \
  -e N8N_RUNNERS_MAX_CONCURRENCY=5 \
  --cpus="2" \
  --memory="2g" \
  n8nio/runners:latest

# Wait for runners to register
echo "Waiting for runners to register..."
sleep 20

# Install ffmpeg (static binary) in both containers
echo "Installing ffmpeg..."
FFMPEG_DIR="/tmp/ffmpeg-install-$$"
mkdir -p "$FFMPEG_DIR"
cd "$FFMPEG_DIR"

# Download static ffmpeg
wget -q https://johnvansickle.com/ffmpeg/releases/ffmpeg-release-amd64-static.tar.xz
tar xf ffmpeg-release-amd64-static.tar.xz
cd ffmpeg-*-amd64-static

# Copy to n8n container
sudo docker cp ffmpeg n8n:/usr/local/bin/
sudo docker cp ffprobe n8n:/usr/local/bin/
sudo docker exec n8n chmod +x /usr/local/bin/ffmpeg /usr/local/bin/ffprobe

# Copy to runners container
sudo docker cp ffmpeg n8n-runners:/usr/local/bin/
sudo docker cp ffprobe n8n-runners:/usr/local/bin/
sudo docker exec n8n-runners chmod +x /usr/local/bin/ffmpeg /usr/local/bin/ffprobe

# Cleanup
rm -rf "$FFMPEG_DIR"

# Verify ffmpeg installation
echo "Verifying ffmpeg installation..."
echo "n8n container: $(sudo docker exec n8n ffmpeg -version 2>&1 | head -1)"
echo "runners container: $(sudo docker exec n8n-runners ffmpeg -version 2>&1 | head -1)"

# Verify deployment
echo ""
echo "=== Deployment Status ==="
sudo docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -E "n8n|NAMES"

echo ""
echo "=== n8n Logs (last 15 lines) ==="
sudo docker logs n8n 2>&1 | tail -15

echo ""
echo "=== Runner Logs ==="
sudo docker logs n8n-runners 2>&1 | tail -10

echo ""
echo "=== Deployment Complete ==="
echo "n8n is available at: https://$N8N_DOMAIN"
echo ""
echo "To test Code nodes, create a workflow with a Code node and run:"
echo "  return { success: true, timestamp: new Date().toISOString() };"
