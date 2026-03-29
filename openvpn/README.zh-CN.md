# OpenVPN SOCKS5 代理

在 Docker 中运行 OpenVPN 客户端并集成 SOCKS5 代理（Dante），通过本地 SOCKS5 端点将流量路由到任意 OpenVPN 服务器。

[English](./README.md)

## 功能特性

- **OpenVPN 客户端** - 使用 `.ovpn` 配置文件连接任意 OpenVPN 服务器
- **SOCKS5 代理** - 内置 Dante 服务器提供 SOCKS5 代理访问
- **智能路由** - 自动处理 `redirect-gateway` 的策略路由
- **多平台支持** - 支持 `linux/amd64` 和 `linux/arm64`
- **健康检查** - 内置容器健康监控

## 快速开始

```bash
# 1. 复制环境变量模板
cp .env.example .env

# 2. 放置你的 OpenVPN 配置文件
# 将 .ovpn 文件复制到当前目录（例如 ./my-config.ovpn）
# 更新 docker-compose.yml 中的配置文件路径

# 3. 构建并启动
docker compose up -d --build

# 4. 查看状态
docker compose ps
docker logs openvpn-socks5
```

## 配置说明

### 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `SOCKS5_PORT` | `1080` | 容器内 SOCKS5 代理端口 |
| `SOCKS5_HOST_PORT` | `10891` | 主机映射端口 |
| `OVPN_CONFIG` | `/etc/openvpn/client.ovpn` | OpenVPN 配置文件路径 |

### 必需文件

- `*.ovpn` - 你的 OpenVPN 客户端配置文件

将 OpenVPN 配置放在与 `docker-compose.yml` 相同的目录：

```
openvpn/
├── docker-compose.yml
├── Dockerfile
├── entrypoint.sh
├── danted.conf
├── my-config.ovpn           # 你的 OpenVPN 配置
└── .env                    # 环境变量
```

### 更新配置文件路径

编辑 `docker-compose.yml` 指向你的配置文件：

```yaml
volumes:
  - ./my-config.ovpn:/etc/openvpn/client.ovpn:ro
```

## 使用方法

### 通过 SOCKS5 连接

```bash
# 使用 curl 通过 SOCKS5
curl --socks5-hostname localhost:10891 https://ifconfig.me

# 使用 curl（另一种方式）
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

### Clash 配置

```yaml
proxies:
  - name: "openvpn-socks5"
    type: socks5
    server: 127.0.0.1
    port: 10891
    udp: true
```

### 独立 Docker Compose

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

## 平台支持

支持 `linux/amd64` 和 `linux/arm64`（Apple Silicon、ARM 服务器）。

多平台构建：
```bash
docker buildx build --platform linux/amd64,linux/arm64 -t openvpn-socks5:latest --push .
```

## 环境要求

- 支持 `--cap-add=NET_ADMIN` 的 Docker
- 主机上必须有 `/dev/net/tun` 设备
  - **Linux**: 默认可用
  - **macOS**: Docker Desktop 自动提供
  - **Windows**: Docker Desktop + WSL2 自动提供

## 故障排查

### VPN 隧道未建立

```bash
# 查看 OpenVPN 日志
docker logs openvpn-socks5

# 检查 TUN 设备
docker exec openvpn-socks5 ls -la /dev/net/tun
```

### SOCKS5 连接被拒绝

```bash
# 检查 SOCKS5 是否监听
docker exec openvpn-socks5 ss -tlnp | grep 1080
```

### 策略路由问题

容器自动配置策略路由以处理 `redirect-gateway`。

```bash
# 检查路由表
docker exec openvpn-socks5 ip route show table 100
docker exec openvpn-socks5 ip rule show
```

## 手动构建镜像

```bash
docker build -t openvpn-socks5:latest .
```

## 开源协议

MIT License
