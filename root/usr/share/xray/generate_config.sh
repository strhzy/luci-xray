#!/bin/sh
# Xray config generator for luci-app-xray
# Generates /etc/xray/config.json from UCI config

XRAY_CONF="/etc/xray/config.json"
XRAY_DIR="/usr/share/xray"
SERVERS_DIR="$XRAY_DIR/servers"
DAT_DIR="/usr/share/xray"
TMP_CONF="/tmp/xray_config.json"

mkdir -p /etc/xray /var/log/xray

config_load "xray"

# Read global settings
config_get log_level global global log_level "warning"
config_get_bool stats_enabled global stats_enabled 1

# Read proxy settings
config_get_bool proxy_enabled proxy enabled 0
config_get proxy_mode proxy mode "tproxy"
config_get tcp_port proxy tcp_port "12345"
config_get udp_port proxy udp_port "12345"
config_get tproxy_mark proxy tproxy_mark "0x01"
config_get tproxy_port proxy tproxy_port "12345"
config_get redir_port proxy redir_port "12346"
config_get bypass_list proxy bypass_list "192.168.0.0/16,10.0.0.0/8,172.16.0.0/12,127.0.0.0/8"

# Read DNS settings
config_get_bool dns_enabled dns enabled 0
config_get dns_listen_ip dns listen_ip "127.0.0.1"
config_get dns_listen_port dns listen_port "1053"
config_get dns_client_subdomain dns client_subdomain "dns.google"
config_get dns_query_strategy dns query_strategy "UseIP"

# Read logging settings
config_get_bool access_log logging access_log 0
config_get_bool error_log logging error_log 1
config_get log_path logging log_path "/var/log/xray"

# Read dat settings
config_get_bool dat_enabled dat enabled 0
config_get dat_path dat dat_path "/usr/share/xray"

# Read outbound settings (default proxy server)
config_get out_tag outbound tag "proxy"
config_get out_protocol outbound protocol "vmess"
config_get out_address outbound address ""
config_get out_port outbound port "443"
config_get out_uuid outbound uuid ""
config_get out_alter_id outbound alter_id "0"
config_get out_security outbound security "auto"
config_get out_network outbound network "tcp"
config_get out_path outbound path ""
config_get out_host outbound host ""
config_get out_server_name outbound server_name ""
config_get_bool out_tls outbound tls_enabled 1
config_get out_flow outbound flow ""
config_get_bool out_ws outbound ws_enabled 0
config_get_bool out_grpc outbound grpc_enabled 0
config_get out_grpc_service_name outbound grpc_service_name ""
config_get_bool out_mux outbound mux_enabled 0
config_get out_mux_concurrency outbound mux_concurrency "8"

generate_route() {
    local route_rules=""
    local dat_rules=""
    
    if [ "$dat_enabled" = "1" ]; then
        dat_rules=$(cat <<DATRULES
        {
            "type": "field",
            "outboundTag": "block",
            "ip": [
                "geoip:private",
                "geoip:cn"
            ]
        },
        {
            "type": "field",
            "outboundTag": "proxy",
            "domain": [
                "geosite:geolocation-!cn"
            ]
        },
        {
            "type": "field",
            "outboundTag": "direct",
            "domain": [
                "geosite:cn",
                "geosite:private"
            ]
        },
        {
            "type": "field",
            "outboundTag": "proxy",
            "ip": [
                "geoip:!cn"
            ]
        }
DATRULES
        )
    fi
    
    # Process bypass list
    local bypass_json=""
    local IFS=','
    for cidr in $bypass_list; do
        cidr=$(echo "$cidr" | xargs)
        [ -z "$cidr" ] && continue
        bypass_json="${bypass_json}\"${cidr}\","
    done
    bypass_json="${bypass_json%,}"
    
    echo "$dat_rules"
}

generate_dns() {
    if [ "$dns_enabled" = "1" ]; then
        cat <<DNSCONF
    "dns": {
        "servers": [
            {
                "address": "https://${dns_client_subdomain}/dns-query",
                "domains": [
                    "geosite:geolocation-!cn",
                    "geosite:google",
                    "geosite:facebook",
                    "geosite:twitter",
                    "geosite:telegram",
                    "geosite:netflix",
                    "geosite:youtube"
                ]
            },
            {
                "address": "https://${dns_client_subdomain}/dns-query",
                "queryStrategy": "${dns_query_strategy}",
                "domains": [
                    "geosite:cn",
                    "geosite:private"
                ]
            },
            "localhost"
        ],
        "clientIp": "114.114.114.114"
    },
DNSCONF
    else
        cat <<DNSNULL
    "dns": {
        "servers": [
            "https://dns.google/dns-query",
            "localhost"
        ]
    },
DNSNULL
    fi
}

generate_outbounds() {
    local selected_server="$1"
    
    # Read selected server config
    local server_file="$SERVERS_DIR/$selected_server"
    
    if [ ! -f "$server_file" ]; then
        server_file="$SERVERS_DIR/server_1.json"
    fi
    
    [ ! -f "$server_file" ] && return
    
    local proto name addr port uuid network path host sni tls security method password alter_id flow
    
    proto=$(grep -o '"protocol"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    name=$(grep -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    addr=$(grep -o '"address"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    port=$(grep -o '"port"[[:space:]]*:[[:space:]]*[0-9]*' "$server_file" | grep -o '[0-9]*$')
    uuid=$(grep -o '"uuid"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    network=$(grep -o '"network"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    path=$(grep -o '"path"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    host=$(grep -o '"host"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    sni=$(grep -o '"server_name"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    tls=$(grep -o '"tls"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    security=$(grep -o '"security"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    method=$(grep -o '"method"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    password=$(grep -o '"password"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    alter_id=$(grep -o '"alter_id"[[:space:]]*:[[:space:]]*[0-9]*' "$server_file" | grep -o '[0-9]*$')
    flow=$(grep -o '"flow"[[:space:]]*:[[:space:]]*"[^"]*"' "$server_file" | cut -d'"' -f4)
    
    [ -z "$port" ] && port="443"
    [ -z "$alter_id" ] && alter_id="0"
    [ -z "$network" ] && network="tcp"
    [ -z "$security" ] && security="auto"
    
    local tls_settings=""
    if [ "$tls" = "tls" ]; then
        tls_settings=',
                "tlsSettings": {
                    "allowInsecure": false,
                    "serverName": "'${sni}'"
                }'
    fi
    
    local ws_settings=""
    if [ "$network" = "ws" ]; then
        ws_settings=',
                "wsSettings": {
                    "path": "'${path}'",
                    "headers": {
                        "Host": "'${host}'"
                    }
                }'
    fi
    
    local grpc_settings=""
    if [ "$network" = "grpc" ]; then
        grpc_settings=',
                "grpcSettings": {
                    "serviceName": "'${host}'"
                }'
    fi
    
    local proxy_settings=""
    case "$proto" in
        vmess)
            proxy_settings=',
                "vnext": [
                    {
                        "address": "'${addr}'",
                        "port": '${port}',
                        "users": [
                            {
                                "id": "'${uuid}'",
                                "alterId": '${alter_id}',
                                "security": "'${security}'"
                            }
                        ]
                    }
                ]'
            ;;
        vless)
            proxy_settings=',
                "vnext": [
                    {
                        "address": "'${addr}'",
                        "port": '${port}',
                        "users": [
                            {
                                "id": "'${uuid}'",
                                "encryption": "'${security}'",
                                "flow": "'${flow}'"
                            }
                        ]
                    }
                ]'
            ;;
        trojan)
            proxy_settings=',
                "servers": [
                    {
                        "address": "'${addr}'",
                        "port": '${port}',
                        "password": "'${password}'"
                    }
                ]'
            ;;
        shadowsocks)
            proxy_settings=',
                "servers": [
                    {
                        "address": "'${addr}'",
                        "port": '${port}',
                        "method": "'${method}'",
                        "password": "'${password}'"
                    }
                ]'
            ;;
    esac
    
    cat <<OUTBOUNDS
    "outbounds": [
        {
            "tag": "proxy",
            "protocol": "${proto}",
            "settings": {${proxy_settings}},
            "streamSettings": {
                "network": "${network}"${tls_settings}${ws_settings}${grpc_settings}
            }
        },
        {
            "tag": "direct",
            "protocol": "freedom",
            "settings": {}
        },
        {
            "tag": "block",
            "protocol": "blackhole",
            "settings": {
                "response": {
                    "type": "http"
                }
            }
        }
    ],
OUTBOUNDS
}

generate_config() {
    local selected_server=""
    local server_count=$(ls "$SERVERS_DIR"/*.json 2>/dev/null | wc -l)
    
    if [ "$server_count" -gt 0 ]; then
        selected_server="server_1.json"
    fi
    
    local route_rules
    route_rules=$(generate_route)
    
    local bypass_json=""
    local IFS=','
    for cidr in $bypass_list; do
        cidr=$(echo "$cidr" | xargs)
        [ -z "$cidr" ] && continue
        bypass_json="${bypass_json}\"${cidr}\","
    done
    bypass_json="${bypass_json%,}"
    
    # Build complete config
    cat > "$TMP_CONF" <<JSONEOF
{
    "log": {
        "loglevel": "${log_level}",
        "access": $(if [ "$access_log" = "1" ]; then echo "\"${log_path}/access.log\""; else echo "null"; fi),
        "error": $(if [ "$error_log" = "1" ]; then echo "\"${log_path}/error.log\""; else echo "null"; fi)
    },
    $(generate_dns)
    "inbounds": [
        {
            "tag": "tproxy-in",
            "port": ${tproxy_port},
            "protocol": "dokodemo-door",
            "listen": "0.0.0.0",
            "settings": {
                "network": "tcp,udp",
                "followRedirect": true
            },
            "sniffing": {
                "enabled": true,
                "destOverride": ["http", "tls", "quic"]
            },
            "streamSettings": {
                "sockopt": {
                    "tproxy": "tproxy",
                    "mark": ${tproxy_mark}
                }
            }
        },
        {
            "tag": "dns-in",
            "port": 5353,
            "protocol": "dokodemo-door",
            "listen": "127.0.0.1",
            "settings": {
                "address": "127.0.0.1",
                "port": 53,
                "network": "tcp,udp"
            }
        }
    ],
    $(generate_outbounds "$selected_server")
    "routing": {
        "domainStrategy": "IPIfNonMatch",
        "rules": [
            {
                "type": "field",
                "inboundTag": ["dns-in"],
                "outboundTag": "dns-out"
            },
            {
                "type": "field",
                "ip": ["${bypass_json}"],
                "outboundTag": "direct"
            },
${route_rules}
            {
                "type": "field",
                "port": 53,
                "outboundTag": "dns-out"
            },
            {
                "type": "field",
                "outboundTag": "proxy"
            }
        ]
    }
}
JSONEOF

    # Validate and install config
    if command -v xray >/dev/null 2>&1; then
        if xray run -test -c "$TMP_CONF" 2>/dev/null; then
            cp "$TMP_CONF" "$XRAY_CONF"
            echo "Config generated successfully"
            return 0
        else
            echo "Config validation failed"
            return 1
        fi
    else
        cp "$TMP_CONF" "$XRAY_CONF"
        echo "Config generated (xray not found for validation)"
        return 0
    fi
}

case "$1" in
    generate)
        generate_config
        ;;
    *)
        echo "Usage: $0 generate"
        exit 1
        ;;
esac
