#!/bin/bash
set -euo pipefail

SOCKS5_PORT=${SOCKS5_PORT:-1080}
HTTP_PORT=${HTTP_PORT:-8080}
SUB_UPDATE_INTERVAL=${SUB_UPDATE_INTERVAL:-3600}  # seconds, 0 = disable

log() { echo "[entrypoint] $*"; }

# ── Initial subscription fetch & config build ──────────────────────────────
log "Fetching subscription(s) and building config..."
/update-sub.sh

# Validate config
if ! xray run -test -config /etc/xray/config.json > /dev/null 2>&1; then
    log "ERROR: xray config validation failed"
    cat /etc/xray/config.json
    exit 1
fi
log "Config OK"

# ── Setup cron for auto-update ─────────────────────────────────────────────
if [ "$SUB_UPDATE_INTERVAL" -gt 0 ]; then
    CRON_MIN=$(( SUB_UPDATE_INTERVAL / 60 ))
    [ "$CRON_MIN" -lt 1 ] && CRON_MIN=1
    log "Auto-update every ${CRON_MIN} minute(s)"
    # Write cron job: update sub then reload xray via signal
    echo "*/${CRON_MIN} * * * * /update-sub.sh && kill -HUP \$(cat /var/run/xray.pid 2>/dev/null) 2>/dev/null || true" \
        > /etc/crontabs/root
    crond -b -L /var/log/xray/crond.log
    log "Crond started"
else
    log "Auto-update disabled (SUB_UPDATE_INTERVAL=0)"
fi

# ── Start xray ─────────────────────────────────────────────────────────────
log "SOCKS5 proxy on 0.0.0.0:${SOCKS5_PORT}"
log "HTTP  proxy on 0.0.0.0:${HTTP_PORT}"

xray run -config /etc/xray/config.json &
XRAY_PID=$!
echo $XRAY_PID > /var/run/xray.pid
wait $XRAY_PID
