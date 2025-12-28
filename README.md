# Useful Scripts

A collection of deployment and utility scripts.

## n8n Deployment with Task Runners

`n8n-deploy-with-runners.sh` - Deploys n8n with working external task runners for JavaScript and Python Code nodes.

### The Problem This Solves

n8n's external task runners often become "unresponsive" when started too quickly after the main n8n container. This script implements a proper health check to wait for the Task Broker to be ready before starting the runners.

### Prerequisites

- Docker installed
- A Docker network (default: `n8n-network`)
- A Docker volume for data persistence (default: `n8n_data`)

### Usage

```bash
# Basic usage (edit variables in script first)
chmod +x n8n-deploy-with-runners.sh
./n8n-deploy-with-runners.sh

# Or with environment variables
export N8N_DOMAIN="n8n.yourdomain.com"
export N8N_BASIC_AUTH_PASSWORD="your_secure_password"
export RUNNER_TOKEN="your-secret-token"
./n8n-deploy-with-runners.sh
```

### Configuration

Edit these variables in the script or set as environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `RUNNER_TOKEN` | `n8n-runner-secret-2024-secure` | Shared secret between n8n and runners |
| `N8N_DOMAIN` | `n8n.example.com` | Your n8n domain |
| `N8N_BASIC_AUTH_USER` | `admin` | Basic auth username |
| `N8N_BASIC_AUTH_PASSWORD` | `your_secure_password` | Basic auth password |
| `TIMEZONE` | `Asia/Kolkata` | Timezone |
| `DOCKER_NETWORK` | `n8n-network` | Docker network name |

### Key Features

- **Proper health check**: Waits for Task Broker to be ready before starting runners
- **External mode**: Uses separate `n8nio/runners` container for better isolation
- **Auto-restart**: Both containers restart automatically
- **Resource limits**: CPU and memory limits configured
- **ffmpeg included**: Automatically installs static ffmpeg binary for media processing (uses docker cp method since n8n images don't include package managers)

### Troubleshooting

If Code nodes still timeout:

1. Check logs: `sudo docker logs n8n-runners`
2. Verify runners registered: `sudo docker logs n8n | grep "Registered runner"`
3. Restart runners: `sudo docker restart n8n-runners`

### Version Compatibility

- n8n: 2.1.4+ (latest recommended)
- runners: Must match n8n version (use `latest` tag for both)
