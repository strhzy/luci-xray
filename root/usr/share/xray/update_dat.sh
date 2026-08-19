#!/bin/sh
# Update Xray DAT files (GeoIP and GeoSite)

DAT_DIR="/usr/share/xray"
LOG="/tmp/xray_dat_update.log"

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG"
}

update_geoip() {
    local url="$1"
    local output="$DAT_DIR/geoip.dat"
    
    log_msg "Downloading geoip.dat from $url"
    wget -q -O "$output.tmp" "$url" 2>/dev/null
    
    if [ -f "$output.tmp" ] && [ -s "$output.tmp" ]; then
        mv "$output.tmp" "$output"
        log_msg "geoip.dat updated successfully"
        return 0
    else
        rm -f "$output.tmp"
        log_msg "ERROR: Failed to download geoip.dat"
        return 1
    fi
}

update_geosite() {
    local url="$1"
    local output="$DAT_DIR/geosite.dat"
    
    log_msg "Downloading geosite.dat from $url"
    wget -q -O "$output.tmp" "$url" 2>/dev/null
    
    if [ -f "$output.tmp" ] && [ -s "$output.tmp" ]; then
        mv "$output.tmp" "$output"
        log_msg "geosite.dat updated successfully"
        return 0
    else
        rm -f "$output.tmp"
        log_msg "ERROR: Failed to download geosite.dat"
        return 1
    fi
}

update_all_dat() {
    config_load xray
    
    local geoip_url geosite_url
    config_get geoip_url dat geoip_url "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geoip.dat"
    config_get geosite_url dat geosite_url "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geosite.dat"
    
    update_geoip "$geoip_url"
    update_geosite "$geosite_url"
}

case "$1" in
    update)
        update_all_dat
        ;;
    geoip)
        shift
        update_geoip "$1"
        ;;
    geosite)
        shift
        update_geosite "$1"
        ;;
    *)
        echo "Usage: $0 {update|geoip <url>|geosite <url>}"
        exit 1
        ;;
esac
