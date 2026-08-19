#!/bin/sh
# Xray subscription parser
# Supports: vmess://, vless://, trojan://, ss://, ssr://
# Also supports: base64 encoded list, raw JSON configs

XRAY_DIR="/usr/share/xray"
SERVERS_DIR="$XRAY_DIR/servers"
SUB_LOG="/tmp/xray_subscribe.log"

mkdir -p "$SERVERS_DIR"

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$SUB_LOG"
}

url_decode() {
    local url_encoded="${1//+/ }"
    echo -e "$(echo "$url_encoded" | sed 's/\\x\([0-9a-fA-F][0-9a-fA-F]\)/\\x\1/g' | xargs -0 -I {} echo -e {})"
}

base64_decode() {
    echo "$1" | base64 -d 2>/dev/null || echo "$1" | base64 -d -i 2>/dev/null
}

parse_vmess() {
    local link="$1"
    local json_str
    json_str=$(echo "$link" | sed 's/^vmess:\/\///' | base64_decode)
    
    local name addr port uuid aid net path host sni tls type
    name=$(echo "$json_str" | jsonfilter -e '@.ps' 2>/dev/null || echo "$json_str" | grep -o '"ps":"[^"]*"' | cut -d'"' -f4)
    addr=$(echo "$json_str" | grep -o '"add":"[^"]*"' | cut -d'"' -f4)
    port=$(echo "$json_str" | grep -o '"port":"[^"]*"' | cut -d'"' -f4)
    uuid=$(echo "$json_str" | grep -o '"id":"[^"]*"' | cut -d'"' -f4)
    aid=$(echo "$json_str" | grep -o '"aid":"[^"]*"' | cut -d'"' -f4)
    net=$(echo "$json_str" | grep -o '"net":"[^"]*"' | cut -d'"' -f4)
    path=$(echo "$json_str" | grep -o '"path":"[^"]*"' | cut -d'"' -f4)
    host=$(echo "$json_str" | grep -o '"host":"[^"]*"' | cut -d'"' -f4)
    sni=$(echo "$json_str" | grep -o '"sni":"[^"]*"' | cut -d'"' -f4)
    tls=$(echo "$json_str" | grep -o '"tls":"[^"]*"' | cut -d'"' -f4)
    type=$(echo "$json_str" | grep -o '"type":"[^"]*"' | cut -d'"' -f4)

    [ -z "$name" ] && name="vmess-$addr-$port"
    [ -z "$net" ] && net="tcp"
    [ -z "$tls" ] && tls="none"

    cat <<EOF
{
    "protocol": "vmess",
    "name": "$name",
    "address": "$addr",
    "port": $port,
    "uuid": "$uuid",
    "alter_id": ${aid:-0},
    "security": "auto",
    "network": "$net",
    "path": "$path",
    "host": "$host",
    "server_name": "$sni",
    "tls": "$tls",
    "type": "$type"
}
EOF
}

parse_vless() {
    local link="$1"
    local main part
    main=$(echo "$link" | sed 's/^vless:\/\///')

    local params uuid addr port name net path host sni security fp alpn flow
    uuid=$(echo "$main" | cut -d'@' -f1)
    addr=$(echo "$main" | cut -d'@' -f2 | cut -d':'' -f1)
    port=$(echo "$main" | cut -d'@' -f2 | cut -d'?' -f1 | cut -d':' -f2)
    
    local query
    query=$(echo "$main" | grep -o '?[^#]*' | sed 's/^?//')
    name=$(echo "$main" | grep -o '#[^#]*' | sed 's/^#//' | url_decode)
    [ -z "$name" ] && name="vless-$addr-$port"

    net=$(echo "$query" | grep -o 'type=[^&]*' | cut -d'=' -f2)
    path=$(echo "$query" | grep -o 'path=[^&]*' | cut -d'=' -f2 | url_decode)
    host=$(echo "$query" | grep -o 'host=[^&]*' | cut -d'=' -f2 | url_decode)
    sni=$(echo "$query" | grep -o 'sni=[^&]*' | cut -d'=' -f2)
    security=$(echo "$query" | grep -o 'security=[^&]*' | cut -d'=' -f2)
    fp=$(echo "$query" | grep -o 'fp=[^&]*' | cut -d'=' -f2)
    alpn=$(echo "$query" | grep -o 'alpn=[^&]*' | cut -d'=' -f2)
    flow=$(echo "$query" | grep -o 'flow=[^&]*' | cut -d'=' -f2)

    [ -z "$net" ] && net="tcp"
    [ -z "$security" ] && security="none"

    cat <<EOF
{
    "protocol": "vless",
    "name": "$name",
    "address": "$addr",
    "port": $port,
    "uuid": "$uuid",
    "network": "$net",
    "path": "$path",
    "host": "$host",
    "server_name": "$sni",
    "security": "$security",
    "fingerprint": "$fp",
    "alpn": "$alpn",
    "flow": "$flow"
}
EOF
}

parse_trojan() {
    local link="$1"
    local main
    main=$(echo "$link" | sed 's/^trojan:\/\///')

    local password addr port name query sni peer fp alpn
    password=$(echo "$main" | cut -d'@' -f1)
    addr=$(echo "$main" | cut -d'@' -f2 | cut -d':' -f1)
    port=$(echo "$main" | cut -d'@' -f2 | cut -d'?' -f1 | cut -d':' -f2)

    local query
    query=$(echo "$main" | grep -o '?[^#]*' | sed 's/^?//')
    name=$(echo "$main" | grep -o '#[^#]*' | sed 's/^#//' | url_decode)
    [ -z "$name" ] && name="trojan-$addr-$port"

    sni=$(echo "$query" | grep -o 'sni=[^&]*' | cut -d'=' -f2)
    peer=$(echo "$query" | grep -o 'peer=[^&]*' | cut -d'=' -f2)
    fp=$(echo "$query" | grep -o 'fp=[^&]*' | cut -d'=' -f2)
    alpn=$(echo "$query" | grep -o 'alpn=[^&]*' | cut -d'=' -f2)

    cat <<EOF
{
    "protocol": "trojan",
    "name": "$name",
    "address": "$addr",
    "port": $port,
    "password": "$password",
    "server_name": "${sni:-$peer}",
    "fingerprint": "$fp",
    "alpn": "$alpn"
}
EOF
}

parse_ss() {
    local link="$1"
    local main
    main=$(echo "$link" | sed 's/^ss:\/\///')

    local method password addr port name
    method=$(echo "$main" | cut -d'@' -f1 | cut -d':' -f1)
    password=$(echo "$main" | cut -d'@' -f1 | cut -d':' -f2)
    password=$(echo "$password" | base64_decode)
    addr=$(echo "$main" | cut -d'@' -f2 | cut -d':' -f1)
    port=$(echo "$main" | cut -d'@' -f2 | cut -d'#' -f1 | cut -d':' -f2)
    name=$(echo "$main" | grep -o '#[^#]*' | sed 's/^#//' | url_decode)
    [ -z "$name" ] && name="ss-$addr-$port"

    cat <<EOF
{
    "protocol": "shadowsocks",
    "name": "$name",
    "address": "$addr",
    "port": $port,
    "method": "$method",
    "password": "$password"
}
EOF
}

parse_plain_base64() {
    local content="$1"
    local decoded
    decoded=$(echo "$content" | base64_decode)
    
    local count=0
    while IFS= read -r line; do
        line=$(echo "$line" | tr -d '\r')
        [ -z "$line" ] && continue
        
        local result=""
        case "$line" in
            vmess://*) result=$(parse_vmess "$line") ;;
            vless://*) result=$(parse_vless "$line") ;;
            trojan://*) result=$(parse_trojan "$line") ;;
            ss://*) result=$(parse_ss "$line") ;;
        esac
        
        if [ -n "$result" ]; then
            count=$((count + 1))
            echo "$result" > "$SERVERS_DIR/server_${count}.json"
            log_msg "Parsed server #${count}"
        fi
    done <<< "$decoded"
    
    echo "$count"
}

parse_json_config() {
    local content="$1"
    local count=0
    
    if echo "$content" | jsonfilter -e '@.outbounds[*]' >/dev/null 2>&1; then
        local outbounds
        outbounds=$(echo "$content" | jsonfilter -e '@.outbounds[*].tag')
        
        local i=0
        for tag in $outbounds; do
            i=$((i + 1))
            local outbound
            outbound=$(echo "$content" | jsonfilter -e "@.outbounds[$((i-1))]")
            
            local proto
            proto=$(echo "$outbound" | jsonfilter -e '@.protocol')
            
            if [ -n "$proto" ] && [ "$proto" != "freedom" ] && [ "$proto" != "blackhole" ]; then
                count=$((count + 1))
                echo "$outbound" > "$SERVERS_DIR/server_${count}.json"
                log_msg "Extracted outbound #${count} (tag: ${tag})"
            fi
        done
    fi
    
    echo "$count"
}

parse_single_config() {
    local content="$1"
    local count=0
    
    local proto
    proto=$(echo "$content" | jsonfilter -e '@.protocol' 2>/dev/null)
    
    if [ -n "$proto" ] && [ "$proto" != "freedom" ] && [ "$proto" != "blackhole" ]; then
        count=1
        echo "$content" > "$SERVERS_DIR/server_1.json"
        log_msg "Parsed single server config"
    fi
    
    echo "$count"
}

download_subscription() {
    local url="$1"
    local type="$2"
    local sub_index="$3"
    
    log_msg "Downloading subscription: $url (type: $type)"
    
    local content
    content=$(wget -q -O - --timeout=30 "$url" 2>/dev/null)
    
    if [ -z "$content" ]; then
        log_msg "ERROR: Failed to download from $url"
        echo "0"
        return 1
    fi
    
    local count=0
    local server_index=0
    
    case "$type" in
        plain)
            count=$(parse_plain_base64 "$content")
            ;;
        json)
            count=$(parse_json_config "$content")
            [ "$count" -eq 0 ] && count=$(parse_single_config "$content")
            ;;
        auto)
            # Try plain first
            local decoded
            decoded=$(echo "$content" | base64_decode 2>/dev/null)
            if echo "$decoded" | head -1 | grep -qE '^(vmess|vless|trojan|ss)://'; then
                count=$(parse_plain_base64 "$content")
            elif echo "$content" | jsonfilter -e '@.outbounds' >/dev/null 2>&1; then
                count=$(parse_json_config "$content")
            else
                count=$(parse_single_config "$content")
            fi
            ;;
    esac
    
    log_msg "Parsed $count servers from subscription"
    echo "$count"
}

update_all_subscriptions() {
    local total=0
    local config_file="/etc/config/xray"
    
    # Clear old servers
    rm -rf "$SERVERS_DIR"/*.json 2>/dev/null
    
    config_load "xray"
    
    local sub_count=0
    config_foreach process_subscription subscription
    
    log_msg "Total servers: $total"
    echo "$total"
}

process_subscription() {
    local section="$1"
    
    local enabled url type name
    config_get_bool enabled "$section" enabled "0"
    config_get url "$section" url ""
    config_get type "$section" type "plain"
    config_get name "$section" name ""
    
    [ "$enabled" != "1" ] && return
    [ -z "$url" ] && return
    
    log_msg "Processing subscription: $name ($url)"
    
    local count
    count=$(download_subscription "$url" "$type" "$sub_count")
    
    if [ "$count" -gt 0 ]; then
        # Rename files to include subscription index
        local i=1
        while [ "$i" -le "$count" ]; do
            local old_file="$SERVERS_DIR/server_${i}.json"
            local new_file="$SERVERS_DIR/sub${sub_count}_server_${i}.json"
            if [ -f "$old_file" ]; then
                mv "$old_file" "$new_file"
            fi
            i=$((i + 1))
        done
        total=$((total + count))
        sub_count=$((sub_count + 1))
    fi
}

filter_servers() {
    local filter_keywords="$1"
    
    [ -z "$filter_keywords" ] && return
    
    local IFS=','
    for keyword in $filter_keywords; do
        keyword=$(echo "$keyword" | xargs)
        for f in "$SERVERS_DIR"/*.json; do
            [ -f "$f" ] || continue
            if grep -qi "$keyword" "$f" 2>/dev/null; then
                rm -f "$f"
                log_msg "Filtered out: $f (matched: $keyword)"
            fi
        done
    done
}

get_server_count() {
    ls "$SERVERS_DIR"/*.json 2>/dev/null | wc -l
}

get_server_list() {
    local i=0
    for f in "$SERVERS_DIR"/*.json; do
        [ -f "$f" ] || continue
        i=$((i + 1))
        local name
        name=$(grep -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" | cut -d'"' -f4)
        local addr
        addr=$(grep -o '"address"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" | cut -d'"' -f4)
        local port
        port=$(grep -o '"port"[[:space:]]*:[[:space:]]*[0-9]*' "$f" | grep -o '[0-9]*$')
        local proto
        proto=$(grep -o '"protocol"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" | cut -d'"' -f4)
        echo "$i|$name|$addr|$port|$proto"
    done
}

case "$1" in
    update)
        update_all_subscriptions
        ;;
    filter)
        shift
        filter_servers "$1"
        ;;
    count)
        get_server_count
        ;;
    list)
        get_server_list
        ;;
    *)
        echo "Usage: $0 {update|filter <keywords>|count|list}"
        exit 1
        ;;
esac
