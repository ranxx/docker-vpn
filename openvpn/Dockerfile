# Multi-platform: supports linux/amd64 and linux/arm64
FROM alpine:3.19

LABEL maintainer="axing" \
      description="OpenVPN client + SOCKS5 proxy (dante)"

# Install dependencies
RUN apk add --no-cache \
    openvpn \
    dante-server \
    iptables \
    ip6tables \
    bash \
    tini \
    && rm -rf /var/cache/apk/*

# Create necessary directories
RUN mkdir -p /etc/openvpn /etc/dante /var/log/dante /run/openvpn

# Copy configs and entrypoint
COPY entrypoint.sh /entrypoint.sh
COPY danted.conf /etc/dante/danted.conf

RUN chmod +x /entrypoint.sh

# SOCKS5 port
EXPOSE 1080

ENTRYPOINT ["/sbin/tini", "--", "/entrypoint.sh"]
