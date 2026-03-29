#!/bin/bash
set -e

SOCKS5_PORT=${SOCKS5_PORT:-1080}
OVPN_CONFIG=${OVPN_CONFIG:-/etc/openvpn/client.ovpn}

echo "[entrypoint] Starting OpenVPN + SOCKS5 proxy"

# Enable IP forwarding
echo 1 > /proc/sys/net/ipv4/ip_forward 2>/dev/null || sysctl -w net.ipv4.ip_forward=1 2>/dev/null || true

# Check for TUN device
if [ ! -c /dev/net/tun ]; then
    echo "[entrypoint] ERROR: /dev/net/tun not found. Run container with --cap-add=NET_ADMIN --device=/dev/net/tun"
    exit 1
fi

# Check config exists
if [ ! -f "$OVPN_CONFIG" ]; then
    echo "[entrypoint] ERROR: OpenVPN config not found at $OVPN_CONFIG"
    exit 1
fi

# Update dante config with dynamic port
sed -i "s/__SOCKS5_PORT__/${SOCKS5_PORT}/g" /etc/dante/danted.conf

# Start OpenVPN in background
echo "[entrypoint] Starting OpenVPN..."
openvpn --config "$OVPN_CONFIG" \
    --log /var/log/openvpn.log \
    --writepid /run/openvpn/openvpn.pid \
    --daemon

# Wait for tun0 interface to come up
echo "[entrypoint] Waiting for VPN tunnel..."
for i in $(seq 1 30); do
    if ip link show tun0 > /dev/null 2>&1; then
        echo "[entrypoint] VPN tunnel is up"
        break
    fi
    if [ $i -eq 30 ]; then
        echo "[entrypoint] ERROR: VPN tunnel did not come up in 30s"
        cat /var/log/openvpn.log
        exit 1
    fi
    sleep 1
done

# Fix routing for redirect-gateway def1:
# OpenVPN adds 0.0.0.0/1 and 128.0.0.0/1 via tun0, overriding the default route.
# This breaks SOCKS5 because reply packets to eth0 clients also go via tun0.
# Solution: policy routing table 100 forces eth0-sourced replies back via eth0.
ETH0_IP=$(ip -4 addr show eth0 | awk '/inet / {split($2,a,"/"); print a[1]}' | head -1)
ETH0_GW=$(ip route show dev eth0 | awk '/default/ {print $3}' | head -1)
ETH0_NET=$(ip -4 route show dev eth0 | awk '!/default/ {print $1}' | head -1)

if [ -n "$ETH0_IP" ] && [ -n "$ETH0_GW" ]; then
    echo "[entrypoint] Policy routing: eth0 IP=$ETH0_IP GW=$ETH0_GW NET=$ETH0_NET"
    ip route add default via "$ETH0_GW" dev eth0 table 100
    [ -n "$ETH0_NET" ] && ip route add "$ETH0_NET" dev eth0 scope link table 100
    ip rule add from "$ETH0_IP" table 100 priority 100
    [ -n "$ETH0_NET" ] && ip rule add to "$ETH0_NET" table 100 priority 99
    echo "[entrypoint] Policy routing configured"
fi

# MASQUERADE outbound traffic through VPN
iptables -t nat -A POSTROUTING -o tun0 -j MASQUERADE 2>/dev/null || true

# Start dante SOCKS5 server in foreground
echo "[entrypoint] Starting SOCKS5 proxy on port ${SOCKS5_PORT}..."
exec sockd -f /etc/dante/danted.conf
