#!/bin/bash
# update-sub.sh
# Fetch subscriptions, parse VLESS/VMess nodes, generate xray config
set -euo pipefail

SOCKS5_PORT=${SOCKS5_PORT:-1080}
HTTP_PORT=${HTTP_PORT:-8080}
CONFIG_OUT=/etc/xray/config.json
CONFIG_BASE=/etc/xray/config-base.json
SELECT_NODE=${SELECT_NODE:-0}

log() { echo "[update-sub] $*"; }

# ── 1. Resolve subscription URLs ──────────────────────────────────────────
[ -z "${SUB_URLS:-}" ] && [ -n "${SUB_URL:-}" ] && SUB_URLS="$SUB_URL"
if [ -z "${SUB_URLS:-}" ]; then
  log "ERROR: SUB_URLS is not set"; exit 1
fi

RAW_LINES=""
for url in $SUB_URLS; do
  log "Fetching: $url"
  content=$(curl -fsSL --max-time 15 "$url") || { log "WARNING: failed to fetch $url, skipping"; continue; }
  decoded=$(echo "$content" | base64 -d 2>/dev/null) || decoded="$content"
  RAW_LINES="$RAW_LINES"$'\n'"$decoded"
done

[ -z "$(echo "$RAW_LINES" | tr -d '[:space:]')" ] && { log "ERROR: No content fetched"; exit 1; }

# ── 2. Parse proxy URIs into xray outbound JSON ───────────────────────────
parse_vless() {
  local uri="$1"
  local uuid hostport host port params security net sni fp pbk sid path flow name
  uuid=$(echo "$uri" | sed 's|vless://||' | cut -d@ -f1)
  hostport=$(echo "$uri" | sed 's|vless://||' | cut -d@ -f2 | cut -d? -f1)
  params=$(echo "$uri" | grep -o '?[^#]*' | sed 's/^?//')
  name=$(echo "$uri" | grep -o '#.*' | sed 's/^#//' | python3 -c \
    'import sys,urllib.parse; print(urllib.parse.unquote(sys.stdin.read().strip()))' 2>/dev/null || echo "vless-node")
  host=$(echo "$hostport" | rev | cut -d: -f2- | rev)
  port=$(echo "$hostport" | rev | cut -d: -f1 | rev)

  get_param() { echo "$params" | tr '&' '\n' | grep "^${1}=" | cut -d= -f2- | head -1; }
  security=$(get_param security); net=$(get_param type); sni=$(get_param sni)
  fp=$(get_param fp); pbk=$(get_param pbk); sid=$(get_param sid)
  path=$(get_param path); flow=$(get_param flow)

  local stream_sec="none" tls_block="{}"
  if [ "$security" = "reality" ]; then
    stream_sec="reality"
    tls_block=$(jq -n --arg sni "$sni" --arg fp "$fp" --arg pbk "$pbk" --arg sid "$sid" \
      '{serverName:$sni,fingerprint:$fp,publicKey:$pbk,shortId:$sid}')
  elif [ "$security" = "tls" ]; then
    stream_sec="tls"
    tls_block=$(jq -n --arg sni "$sni" '{serverName:$sni,allowInsecure:false}')
  fi

  local net_key net_val
  case "$net" in
    ws)   net_key="wsSettings";   net_val=$(jq -n --arg p "${path:-/}" --arg h "$host" '{path:$p,headers:{Host:$h}}') ;;
    grpc) net_key="grpcSettings"; net_val=$(jq -n --arg s "${path:-GrpcService}" '{serviceName:$s}') ;;
    *)    net_key="tcpSettings";  net_val='{}' ;;
  esac

  jq -n \
    --arg tag "$(echo "$name" | tr ' ()[]' '____')" \
    --arg addr "$host" --argjson port "$port" \
    --arg uuid "$uuid" --arg flow "${flow:-}" \
    --arg network "${net:-tcp}" --arg sec "$stream_sec" \
    --argjson tls "$tls_block" \
    --arg netkey "$net_key" --argjson netval "$net_val" \
    '{
      tag:$tag, protocol:"vless",
      settings:{vnext:[{address:$addr,port:$port,
        users:[{id:$uuid,encryption:"none",flow:$flow}]}]},
      streamSettings:(
        {network:$network,security:$sec}
        | if $sec=="reality" then .+{realitySettings:$tls}
          elif $sec=="tls" then .+{tlsSettings:$tls}
          else . end
        | .+{($netkey):$netval})
    }'
}

parse_vmess() {
  local uri="$1"
  local json
  json=$(echo "$uri" | sed 's|vmess://||' | base64 -d 2>/dev/null) || return 1
  local add port uuid net tls path host sni name aid
  add=$(echo "$json" | jq -r '.add//empty'); [ -z "$add" ] && return 1
  port=$(echo "$json" | jq -r '.port//443')
  uuid=$(echo "$json" | jq -r '.id//empty')
  net=$(echo "$json" | jq -r '.net//"tcp"')
  tls=$(echo "$json" | jq -r '.tls//"none"')
  path=$(echo "$json" | jq -r '.path//"/"')
  host=$(echo "$json" | jq -r '.host//""'); [ -z "$host" ] && host="$add"
  sni=$(echo "$json" | jq -r '.sni//""');  [ -z "$sni" ]  && sni="$host"
  name=$(echo "$json" | jq -r '.ps//"vmess-node"')
  aid=$(echo "$json" | jq -r '.aid//0')

  jq -n \
    --arg tag "$(echo "$name" | tr ' ()[]' '____')" \
    --arg addr "$add" --argjson port "$port" \
    --arg uuid "$uuid" --argjson aid "$aid" \
    --arg net "$net" --arg tls "$tls" \
    --arg path "$path" --arg sni "$sni" --arg host "$host" \
    '{
      tag:$tag, protocol:"vmess",
      settings:{vnext:[{address:$addr,port:$port,
        users:[{id:$uuid,alterId:$aid,security:"auto"}]}]},
      streamSettings:(
        {network:$net,security:(if $tls=="tls" then "tls" else "none" end)}
        | if $tls=="tls" then .+{tlsSettings:{serverName:$sni,allowInsecure:false}} else . end
        | if $net=="ws"  then .+{wsSettings:{path:$path,headers:{Host:$host}}} else . end)
    }'
}

OUTBOUNDS_JSON="[]"
NODE_COUNT=0
while IFS= read -r line; do
  line=$(echo "$line" | tr -d '\r' | xargs 2>/dev/null || true)
  [ -z "$line" ] && continue
  obj=""
  case "$line" in
    vless://*) obj=$(parse_vless "$line" 2>/dev/null) || { log "WARNING: skipping unparseable vless"; continue; } ;;
    vmess://*) obj=$(parse_vmess "$line" 2>/dev/null) || { log "WARNING: skipping unparseable vmess"; continue; } ;;
    *) continue ;;
  esac
  OUTBOUNDS_JSON=$(echo "$OUTBOUNDS_JSON" | jq ". + [$obj]")
  NODE_COUNT=$((NODE_COUNT+1))
done <<< "$RAW_LINES"

[ "$NODE_COUNT" -eq 0 ] && { log "ERROR: No valid nodes parsed"; exit 1; }
log "Parsed $NODE_COUNT node(s)"

# ── 3. Select node(s) ─────────────────────────────────────────────────────
if [ "$SELECT_NODE" = "all" ]; then
  TAGS=$(echo "$OUTBOUNDS_JSON" | jq '[.[].tag]')
  PROXY_OUT="$OUTBOUNDS_JSON"
  ROUTING_TAG="balancer"
  BALANCERS=$(jq -n --argjson t "$TAGS" '[{tag:"balancer",selector:$t,strategy:{type:"random"}}]')
else
  IDX=${SELECT_NODE:-0}
  SEL=$(echo "$OUTBOUNDS_JSON" | jq ".[${IDX}] // .[0]")
  ROUTING_TAG=$(echo "$SEL" | jq -r '.tag')
  log "Using node [$IDX]: $ROUTING_TAG"
  PROXY_OUT=$(echo "[]" | jq ". + [$SEL]")
  BALANCERS="[]"
fi

FINAL_OUT=$(echo "$PROXY_OUT" | jq \
  '. + [{tag:"direct",protocol:"freedom"},{tag:"blocked",protocol:"blackhole"}]')

# ── 4. Build final config ─────────────────────────────────────────────────
INBOUNDS=$(jq -n --argjson sp "$SOCKS5_PORT" --argjson hp "$HTTP_PORT" '
[{
  tag:"socks-in",port:$sp,listen:"0.0.0.0",protocol:"socks",
  settings:{auth:"noauth",udp:true},
  sniffing:{enabled:true,destOverride:["http","tls"]}
},{
  tag:"http-in",port:$hp,listen:"0.0.0.0",protocol:"http",
  settings:{allowTransparent:false}
}]')

RULES=$(jq -n --arg rt "$ROUTING_TAG" '
[{type:"field",ip:["geoip:private"],outboundTag:"direct"},
 {type:"field",domain:["geosite:category-ads-all"],outboundTag:"blocked"},
 {type:"field",network:"tcp,udp",outboundTag:$rt}]')

jq \
  --argjson inbounds "$INBOUNDS" \
  --argjson outbounds "$FINAL_OUT" \
  --argjson balancers "$BALANCERS" \
  --argjson rules "$RULES" \
  '.inbounds=$inbounds | .outbounds=$outbounds
   | .balancing.balancers=$balancers
   | .routing.rules=$rules' \
  "$CONFIG_BASE" > "${CONFIG_OUT}.tmp" && mv "${CONFIG_OUT}.tmp" "$CONFIG_OUT"

log "Config written: $CONFIG_OUT ($NODE_COUNT nodes, routing->$ROUTING_TAG)"
