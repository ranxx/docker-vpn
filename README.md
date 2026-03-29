# Docker VPN Stack

Unified Docker deployment for OpenVPN and V2Ray (Xray) proxy services. Deploy one or both services together with a single command.

[中文文档](./README.zh-CN.md)

## Services

| Service | Protocol | Port (Default) | Description |
|---------|----------|----------------|-------------|
| OpenVPN | SOCKS5 | `10891` | OpenVPN client + Dante SOCKS5 proxy |
| V2Ray | SOCKS5/HTTP | `10808/10809` | Xray core with subscription support |

## Quick Start

### Prerequisites

- Docker Engine 20.10+
- Docker Compose v2+

### Run All Services

```bash
# 1. Copy environment template
cp .env.example .env

# 2. Edit .env with your configuration
# Set V2RAY_SUB_URLS with your subscription URL

# 3. Build and start all services
docker compose up -d --build

# 4. Check status
docker compose ps
```

### Run Individual Service

```bash
# OpenVPN only
cd openvpn && docker compose up -d

# V2Ray only
cd v2ray && docker compose up -d
```

## Configuration

### Unified Environment (.env)

```env
# OpenVPN
OPENVPN_SOCKS5_HOST_PORT=10891

# V2Ray
V2RAY_SOCKS5_HOST_PORT=10808
V2RAY_HTTP_HOST_PORT=10809
V2RAY_SUB_URLS=https://your.sub.url/path
V2RAY_SELECT_NODE=0
V2RAY_SUB_UPDATE_INTERVAL=3600
```

See each service directory for detailed configuration options:
- [OpenVPN](openvpn/README.md)
- [V2Ray](v2ray/README.md)

## Usage

### Check Running Services

```bash
docker compose ps
```

### View Logs

```bash
# All services
docker compose logs -f

# Specific service
docker compose logs -f openvpn
docker compose logs -f v2ray
```

### Stop Services

```bash
docker compose down
```

## Network Access

| Service | Address | Protocol |
|---------|---------|----------|
| OpenVPN SOCKS5 | `localhost:10891` | SOCKS5 |
| V2Ray SOCKS5 | `localhost:10808` | SOCKS5 |
| V2Ray HTTP | `localhost:10809` | HTTP |

### Test Connection

```bash
# OpenVPN
curl --socks5-hostname localhost:10891 https://ifconfig.me

# V2Ray SOCKS5
curl --socks5-hostname localhost:10808 https://ifconfig.me

# V2Ray HTTP
curl -x http://localhost:10809 https://ifconfig.me
```

## Project Structure

```
docker-vpn/
├── docker-compose.yml        # Unified deployment
├── .env.example             # Environment template
├── README.md                 # English documentation
├── README.zh-CN.md           # Chinese documentation
├── openvpn/                 # OpenVPN + SOCKS5 service
│   ├── README.md
│   ├── README.zh-CN.md
│   ├── docker-compose.yml
│   ├── Dockerfile
│   ├── entrypoint.sh
│   ├── danted.conf
│   └── README.md
└── v2ray/                   # V2Ray (Xray) service
    ├── README.md
    ├── README.zh-CN.md
    ├── docker-compose.yml
    ├── Dockerfile
    ├── entrypoint.sh
    ├── update-sub.sh
    └── config-base.json
```

## Development

### Build Images

```bash
# Build all images
docker compose build

# Build specific service
docker compose build openvpn
docker compose build v2ray
```

### Multi-platform Build

```bash
# OpenVPN
docker buildx build --platform linux/amd64,linux/arm64 \
  -t docker-vpn/openvpn:latest ./openvpn --push

# V2Ray
docker buildx build --platform linux/amd64,linux/arm64 \
  -t docker-vpn/v2ray:latest ./v2ray --push
```

## License

MIT License
