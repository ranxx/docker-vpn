# V2Ray (Xray) SOCKS5/HTTP Proxy

Docker image that runs Xray core with automatic subscription fetching and proxy configuration. Supports VLESS, VMess, Trojan protocols with TLS and Reality.

[中文文档](./README.zh-CN.md)

## Features

- **Xray Core** - Supports VLESS, VMess, Trojan, Shadowsocks
- **Auto-subscription** - Fetch and parse proxy nodes from subscription URLs
- **Auto-update** - Automatic subscription refresh at configurable intervals
- **Dual Protocol** - Both SOCKS5 and HTTP proxies
- **Load Balancing** - Option to load-balance across multiple nodes
- **Multi-platform** - Supports `linux/amd64` and `linux/arm64`
- **Health checks** - Built-in container health monitoring

## Quick Start

```bash
# 1. Copy and configure environment
cp .env.example .env

# 2. Edit .env and set your subscription URL
# SUB_URLS=https://your.sub.url/path

# 3. Build and run
docker compose up -d --build

# 4. Check status
docker compose ps
docker logs xray-socks5
```

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `SOCKS5_PORT` | `10808` | SOCKS5 proxy port inside container |
| `SOCKS5_HOST_PORT` | `10808` | Host port to expose SOCKS5 proxy |
| `HTTP_PORT` | `10809` | HTTP proxy port inside container |
| `HTTP_HOST_PORT` | `10809` | Host port to expose HTTP proxy |
| `SUB_URLS` | - | Subscription URLs (space-separated) |
| `SELECT_NODE` | `0` | Node index (0-based), or "all" for load-balancing |
| `SUB_UPDATE_INTERVAL` | `3600` | Auto-update interval in seconds (0 = disable) |

### Subscription URL

```env
# Single subscription
SUB_URLS=https://example.com/sub/your-subscribe-link

# Multiple subscriptions (space-separated)
SUB_URLS=https://sub1.example.com/path https://sub2.example.com/path
```

### Node Selection

```env
# Use first node (default)
SELECT_NODE=0

# Use third node
SELECT_NODE=2

# Load balance across all nodes
SELECT_NODE=all
```

### Auto-update

```env
# Update every hour (default)
SUB_UPDATE_INTERVAL=3600

# Update every 15 minutes
SUB_UPDATE_INTERVAL=900

# Disable auto-update
SUB_UPDATE_INTERVAL=0
```

## Usage

### Connect via SOCKS5

```bash
# Using curl with SOCKS5
curl --socks5-hostname localhost:10808 https://ifconfig.me

# Using curl (alternative)
curl -x socks5h://localhost:10808 https://ifconfig.me
```

### Connect via HTTP

```bash
# Using curl with HTTP proxy
curl -x http://localhost:10809 https://ifconfig.me
```

### Python Requests

```python
import requests

# SOCKS5
proxies = {
    'http': 'socks5h://localhost:10808',
    'https': 'socks5h://localhost:10808'
}
response = requests.get('https://ifconfig.me', proxies=proxies)

# HTTP
proxies = {
    'http': 'http://localhost:10809',
    'https': 'http://localhost:10809'
}
response = requests.get('https://ifconfig.me', proxies=proxies)
```

### Clash Configuration

```yaml
proxies:
  - name: "xray-socks5"
    type: socks5
    server: 127.0.0.1
    port: 10808
    udp: true

  - name: "xray-http"
    type: http
    server: 127.0.0.1
    port: 10809
```

### Standalone Docker Compose

```yaml
version: '3.8'

services:
  xray:
    build: .
    image: xray-socks5:latest
    container_name: xray-socks5
    restart: unless-stopped
    ports:
      - "10808:10808"
      - "10809:10809"
    environment:
      - SOCKS5_PORT=10808
      - HTTP_PORT=10809
      - SUB_URLS=https://your.sub.url/path
      - SELECT_NODE=0
      - SUB_UPDATE_INTERVAL=3600
    dns:
      - 8.8.8.8
      - 1.1.1.1
```

## Supported Protocols

- **VLESS** - TLS, Reality, WebSocket, gRPC
- **VMess** - TLS, WebSocket
- **Trojan** - TLS, WebSocket, gRPC

## Manual Node Configuration

If you prefer not to use subscriptions, you can create a custom config:

1. Edit `config-base.json` to define your inbound/outbound
2. Mount your config at `/etc/xray/config.json`
3. Set `SUB_URLS` to empty in your environment

## Platform Support

Supports `linux/amd64` and `linux/arm64` (Apple Silicon, ARM servers).

Multi-platform build:
```bash
docker buildx build --platform linux/amd64,linux/arm64 -t xray-socks5:latest --push .
```

## Troubleshooting

### No valid nodes parsed

```bash
# Check subscription fetch logs
docker logs xray-socks5

# Test subscription manually
curl -fsSL "https://your.sub.url/path" | base64 -d
```

### Connection issues

```bash
# Check Xray logs
docker logs xray-socks5

# Verify Xray is running
docker exec xray-socks5 xray stats
```

### Update subscription manually

```bash
# Trigger manual update
docker exec xray-socks5 /update-sub.sh

# Reload Xray with new config
docker exec xray-socks5 kill -HUP $(cat /var/run/xray.pid)
```

## Project Structure

```
v2ray/
├── docker-compose.yml       # Docker Compose configuration
├── Dockerfile               # Docker image definition
├── entrypoint.sh            # Container startup script
├── update-sub.sh            # Subscription update script
├── config-base.json         # Base Xray configuration
├── .env                     # Environment variables
└── .env.example             # Example environment
```

## Build Manually

```bash
docker build -t xray-socks5:latest .
```

## License

MIT License
