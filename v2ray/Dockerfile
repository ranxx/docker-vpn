# Multi-platform: supports linux/amd64 and linux/arm64
FROM alpine:3.19

LABEL maintainer="axing" \
      description="Xray client with VLESS+Reality support, subscription auto-update, SOCKS5/HTTP proxy"

# Install dependencies
RUN apk add --no-cache \
    bash \
    curl \
    unzip \
    ca-certificates \
    tini \
    jq \
    dcron \
    && rm -rf /var/cache/apk/*

# Install xray (supports VLESS+Reality, VMESS, VLESS, Trojan, etc.)
RUN set -ex && \
    ARCH=$(uname -m) && \
    case "$ARCH" in \
        x86_64)  XRAY_ARCH="64" ;; \
        aarch64) XRAY_ARCH="arm64-v8a" ;; \
        armv7l)  XRAY_ARCH="arm32-v7a" ;; \
        *)       echo "Unsupported arch: $ARCH" && exit 1 ;; \
    esac && \
    VERSION=$(curl -fsSL https://api.github.com/repos/XTLS/Xray-core/releases/latest | jq -r '.tag_name') && \
    echo "Installing Xray ${VERSION} for ${XRAY_ARCH}" && \
    curl -fsSL "https://github.com/XTLS/Xray-core/releases/download/${VERSION}/Xray-linux-${XRAY_ARCH}.zip" \
        -o /tmp/xray.zip && \
    unzip /tmp/xray.zip xray geoip.dat geosite.dat -d /tmp/xray_extract && \
    install -m 755 /tmp/xray_extract/xray /usr/local/bin/xray && \
    mkdir -p /usr/local/share/xray && \
    install -m 644 /tmp/xray_extract/geoip.dat /usr/local/share/xray/geoip.dat && \
    install -m 644 /tmp/xray_extract/geosite.dat /usr/local/share/xray/geosite.dat && \
    rm -rf /tmp/xray.zip /tmp/xray_extract

# Create necessary directories
RUN mkdir -p /etc/xray /var/log/xray /usr/local/share/xray

# Copy scripts and configs
COPY entrypoint.sh /entrypoint.sh
COPY update-sub.sh /update-sub.sh
COPY config-base.json /etc/xray/config-base.json

RUN chmod +x /entrypoint.sh /update-sub.sh

# SOCKS5 and HTTP proxy ports
EXPOSE 1080 8080

ENTRYPOINT ["/sbin/tini", "--", "/entrypoint.sh"]
