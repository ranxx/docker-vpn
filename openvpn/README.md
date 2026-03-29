# OpenVPN SOCKS5 Proxy

Docker image that runs OpenVPN client with an integrated SOCKS5 proxy (Dante). Route your traffic through any OpenVPN server with a local SOCKS5 endpoint.

[中文文档](./README.zh-CN.md)

## Features

- **OpenVPN Client** - Connect to any OpenVPN server using your `.ovpn` config
- **SOCKS5 Proxy** - Built-in Dante server for SOCKS5 proxy access
- **Auto-routing** - Smart policy routing handles `redirect-gateway` properly
- **Multi-platform** - Supports `linux/amd64` and `linux/arm64`
- **Health checks** - Built-in container health monitoring

## Quick Start

```bash
# 1. Copy and configure environment
cp .env.example .env

# 2. Place your OpenVPN config
# Copy your .ovpn file to the directory (e.g., ./my-config.ovpn)
# Update docker-compose.yml to point to your config file

# 3. Build and run
docker compose up -d --build

# 4. Check status
docker compose ps
docker logs openvpn-socks5
```

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `SOCKS5_PORT` | `1080` | SOCKS5 proxy port inside container |
| `SOCKS5_HOST_PORT` | `10891` | Host port to expose SOCKS5 proxy |
| `OVPN_CONFIG` | `/etc/openvpn/client.ovpn` | Path to OpenVPN config file |

### Required Files

- `*.ovpn` - Your OpenVPN client configuration file

Place your OpenVPN config in the same directory as `docker-compose.yml`:

```
openvpn/
├── docker-compose.yml
├── Dockerfile
├── entrypoint.sh
├── danted.conf
├── my-config.ovpn              # Your OpenVPN config
└── .env                       # Environment variables
```

### Update OpenVPN Config Path

Edit `docker-compose.yml` to point to your config file:

```yaml
volumes:
  - ./my-config.ovpn:/etc/openvpn/client.ovpn:ro
```

## Usage

### Connect via SOCKS5

```bash
# Using curl with SOCKS5
curl --socks5-hostname localhost:10891 https://ifconfig.me

# Using curl (alternative)
curl -x socks5h://localhost:10891 https://ifconfig.me
```

### Python Requests

```python
import requests

proxies = {
    'http': 'socks5h://localhost:10891',
    'https': 'socks5h://localhost:10891'
}

response = requests.get('https://ifconfig.me', proxies=proxies)
print(response.text)
```

### Clash Configuration

```yaml
proxies:
  - name: "openvpn-socks5"
    type: socks5
    server: 127.0.0.1
    port: 10891
    udp: true
```

### Standalone Docker Compose

```yaml
version: '3.8'

services:
  openvpn:
    build: .
    image: openvpn-socks5:latest
    container_name: openvpn-socks5
    restart: unless-stopped
    cap_add:
      - NET_ADMIN
    devices:
      - /dev/net/tun:/dev/net/tun
    volumes:
      - ./my-config.ovpn:/etc/openvpn/client.ovpn:ro
    ports:
      - "10891:1080"
    environment:
      - SOCKS5_PORT=1080
    dns:
      - 8.8.8.8
      - 1.1.1.1
```

## Platform Support

Supports `linux/amd64` and `linux/arm64` (Apple Silicon, ARM servers).

Multi-platform build:
```bash
docker buildx build --platform linux/amd64,linux/arm64 -t openvpn-socks5:latest --push .
```

## Requirements

- Docker with `--cap-add=NET_ADMIN` support
- `/dev/net/tun` device available on host
  - **Linux**: available by default
  - **macOS**: Docker Desktop provides it automatically
  - **Windows**: Docker Desktop with WSL2 provides it automatically

## Troubleshooting

### VPN tunnel not coming up

```bash
# Check OpenVPN logs
docker logs openvpn-socks5

# Verify TUN device
docker exec openvpn-socks5 ls -la /dev/net/tun
```

### SOCKS5 connection refused

```bash
# Check if SOCKS5 is listening
docker exec openvpn-socks5 ss -tlnp | grep 1080
```

### Policy routing issues

The container automatically configures policy routing to handle `redirect-gateway`.

```bash
# Check routing tables
docker exec openvpn-socks5 ip route show table 100
docker exec openvpn-socks5 ip rule show
```

## Build Manually

```bash
docker build -t openvpn-socks5:latest .
```

## License

MIT License
