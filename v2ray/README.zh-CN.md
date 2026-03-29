# V2Ray (Xray) SOCKS5/HTTP 代理

在 Docker 中运行 Xray 核心，支持自动订阅获取和代理配置。支持 VLESS、VMess、Trojan 协议及 TLS、Reality。

[English](./README.md)

## 功能特性

- **Xray 核心** - 支持 VLESS、VMess、Trojan、Shadowsocks
- **自动订阅** - 从订阅链接获取和解析代理节点
- **自动更新** - 可配置间隔自动刷新订阅
- **双协议支持** - 同时提供 SOCKS5 和 HTTP 代理
- **负载均衡** - 支持跨多个节点负载均衡
- **多平台支持** - 支持 `linux/amd64` 和 `linux/arm64`
- **健康检查** - 内置容器健康监控

## 快速开始

```bash
# 1. 复制环境变量模板
cp .env.example .env

# 2. 编辑 .env，设置你的订阅链接
# SUB_URLS=https://你的订阅链接

# 3. 构建并启动
docker compose up -d --build

# 4. 查看状态
docker compose ps
docker logs xray-socks5
```

## 配置说明

### 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `SOCKS5_PORT` | `10808` | 容器内 SOCKS5 代理端口 |
| `SOCKS5_HOST_PORT` | `10808` | 主机映射端口 |
| `HTTP_PORT` | `10809` | 容器内 HTTP 代理端口 |
| `HTTP_HOST_PORT` | `10809` | 主机映射端口 |
| `SUB_URLS` | - | 订阅链接（多个用空格分隔） |
| `SELECT_NODE` | `0` | 节点索引（从 0 开始），或 "all" 表示负载均衡 |
| `SUB_UPDATE_INTERVAL` | `3600` | 自动更新间隔（秒），0 表示禁用 |

### 订阅链接

```env
# 单个订阅
SUB_URLS=https://example.com/sub/你的订阅链接

# 多个订阅（空格分隔）
SUB_URLS=https://sub1.example.com/path https://sub2.example.com/path
```

### 节点选择

```env
# 使用第一个节点（默认）
SELECT_NODE=0

# 使用第三个节点
SELECT_NODE=2

# 跨所有节点负载均衡
SELECT_NODE=all
```

### 自动更新

```env
# 每小时更新一次（默认）
SUB_UPDATE_INTERVAL=3600

# 每 15 分钟更新一次
SUB_UPDATE_INTERVAL=900

# 禁用自动更新
SUB_UPDATE_INTERVAL=0
```

## 使用方法

### 通过 SOCKS5 连接

```bash
# 使用 curl 通过 SOCKS5
curl --socks5-hostname localhost:10808 https://ifconfig.me

# 使用 curl（另一种方式）
curl -x socks5h://localhost:10808 https://ifconfig.me
```

### 通过 HTTP 连接

```bash
# 使用 curl 通过 HTTP 代理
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

### Clash 配置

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

### 独立 Docker Compose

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
      - SUB_URLS=https://你的订阅链接
      - SELECT_NODE=0
      - SUB_UPDATE_INTERVAL=3600
    dns:
      - 8.8.8.8
      - 1.1.1.1
```

## 支持的协议

- **VLESS** - TLS、Reality、WebSocket、gRPC
- **VMess** - TLS、WebSocket
- **Trojan** - TLS、WebSocket、gRPC

## 手动节点配置

如果不使用订阅，可以自定义配置：

1. 编辑 `config-base.json` 定义入站/出站配置
2. 将配置挂载到 `/etc/xray/config.json`
3. 在环境变量中将 `SUB_URLS` 设为空

## 平台支持

支持 `linux/amd64` 和 `linux/arm64`（Apple Silicon、ARM 服务器）。

多平台构建：
```bash
docker buildx build --platform linux/amd64,linux/arm64 -t xray-socks5:latest --push .
```

## 故障排查

### 无法解析有效节点

```bash
# 查看订阅获取日志
docker logs xray-socks5

# 手动测试订阅
curl -fsSL "https://你的订阅链接" | base64 -d
```

### 连接问题

```bash
# 查看 Xray 日志
docker logs xray-socks5

# 检查 Xray 运行状态
docker exec xray-socks5 xray stats
```

### 手动更新订阅

```bash
# 触发手动更新
docker exec xray-socks5 /update-sub.sh

# 使用新配置重载 Xray
docker exec xray-socks5 kill -HUP $(cat /var/run/xray.pid)
```

## 项目结构

```
v2ray/
├── docker-compose.yml       # Docker Compose 配置
├── Dockerfile              # Docker 镜像定义
├── entrypoint.sh           # 容器启动脚本
├── update-sub.sh           # 订阅更新脚本
├── config-base.json        # Xray 基础配置
├── .env                    # 环境变量
└── .env.example            # 环境变量模板
```

## 手动构建镜像

```bash
docker build -t xray-socks5:latest .
```

## 开源协议

MIT License
