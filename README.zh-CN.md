# Docker VPN 部署套件

一键部署 OpenVPN 和 V2Ray (Xray) 代理服务的 Docker 组合方案。通过单一命令即可启动一个或全部服务。

[English](./README.md)

## 服务概览

| 服务 | 协议 | 默认端口 | 说明 |
|------|------|----------|------|
| OpenVPN | SOCKS5 | `10891` | OpenVPN 客户端 + Dante SOCKS5 代理 |
| V2Ray | SOCKS5/HTTP | `10808/10809` | Xray 核心，支持订阅自动更新 |

## 快速开始

### 环境要求

- Docker Engine 20.10+
- Docker Compose v2+

### 启动所有服务

```bash
# 1. 复制环境变量模板
cp .env.example .env

# 2. 编辑 .env 文件，配置你的订阅链接
# 设置 V2RAY_SUB_URLS 为你的订阅地址

# 3. 构建并启动所有服务
docker compose up -d --build

# 4. 查看服务状态
docker compose ps
```

### 单独启动某个服务

```bash
# 仅启动 OpenVPN
cd openvpn && docker compose up -d

# 仅启动 V2Ray
cd v2ray && docker compose up -d
```

## 配置说明

### 统一环境变量 (.env)

```env
# OpenVPN 配置
OPENVPN_SOCKS5_HOST_PORT=10891

# V2Ray 配置
V2RAY_SOCKS5_HOST_PORT=10808
V2RAY_HTTP_HOST_PORT=10809
V2RAY_SUB_URLS=https://你的订阅链接
V2RAY_SELECT_NODE=0
V2RAY_SUB_UPDATE_INTERVAL=3600
```

详细配置说明请查阅各服务目录的文档：
- [OpenVPN 详细配置](openvpn/README.md)
- [V2Ray 详细配置](v2ray/README.md)

## 常用操作

### 查看服务状态

```bash
docker compose ps
```

### 查看日志

```bash
# 所有服务日志
docker compose logs -f

# 特定服务日志
docker compose logs -f openvpn
docker compose logs -f v2ray
```

### 停止服务

```bash
docker compose down
```

### 重启服务

```bash
docker compose restart
```

## 网络访问

| 服务 | 地址 | 协议 |
|------|------|------|
| OpenVPN SOCKS5 | `localhost:10891` | SOCKS5 |
| V2Ray SOCKS5 | `localhost:10808` | SOCKS5 |
| V2Ray HTTP | `localhost:10809` | HTTP |

### 测试连接

```bash
# OpenVPN
curl --socks5-hostname localhost:10891 https://ifconfig.me

# V2Ray SOCKS5
curl --socks5-hostname localhost:10808 https://ifconfig.me

# V2Ray HTTP
curl -x http://localhost:10809 https://ifconfig.me
```

## 项目结构

```
docker-vpn/
├── docker-compose.yml        # 统一部署配置
├── .env.example             # 环境变量模板
├── README.md                # 英文文档
├── README.zh-CN.md          # 中文文档
├── openvpn/                 # OpenVPN + SOCKS5 服务
│   ├── README.md
│   ├── README.zh-CN.md
│   ├── docker-compose.yml
│   ├── Dockerfile
│   ├── entrypoint.sh
│   └── danted.conf
└── v2ray/                   # V2Ray (Xray) 服务
    ├── README.md
    ├── README.zh-CN.md
    ├── docker-compose.yml
    ├── Dockerfile
    ├── entrypoint.sh
    ├── update-sub.sh
    └── config-base.json
```

## 开发指南

### 构建镜像

```bash
# 构建所有镜像
docker compose build

# 构建特定服务
docker compose build openvpn
docker compose build v2ray
```

### 多平台构建

```bash
# OpenVPN
docker buildx build --platform linux/amd64,linux/arm64 \
  -t docker-vpn/openvpn:latest ./openvpn --push

# V2Ray
docker buildx build --platform linux/amd64,linux/arm64 \
  -t docker-vpn/v2ray:latest ./v2ray --push
```

## 常见问题

### TUN 设备不可用

确保 Docker 有权限访问 TUN 设备：
- **Linux**: 默认支持
- **macOS**: Docker Desktop 自动支持
- **Windows**: Docker Desktop + WSL2 自动支持

### 订阅链接获取失败

```bash
# 检查日志
docker compose logs v2ray

# 手动测试订阅
curl -fsSL "你的订阅链接" | base64 -d
```

### 端口冲突

如果默认端口被占用，修改 `.env` 中的端口配置。

## 开源协议

MIT License
