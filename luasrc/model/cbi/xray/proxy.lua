local m, s, o

m = Map("xray", translate("Transparent Proxy"),
    translate("Configure transparent proxy settings. When enabled, all LAN traffic matching routing rules will go through Xray."))

s = m:section(TypedSection, "proxy", translate("Proxy Settings"))
s.anonymous = true
s.addremove = false

o = s:option(Flag, "enabled", translate("Enable Transparent Proxy"))
o.default = "0"
o.rmempty = false

o = s:option(ListValue, "mode", translate("Proxy Mode"))
o:value("tproxy", translate("TPROXY (Recommended)"))
o:value("redirect", translate("REDIRECT"))
o.default = "tproxy"

o = s:option(Value, "tcp_port", translate("TCP Proxy Port"))
o.rmempty = false
o.default = "12345"
o.datatype = "port"

o = s:option(Value, "udp_port", translate("UDP Proxy Port"))
o.rmempty = false
o.default = "12345"
o.datatype = "port"

o = s:option(Value, "tproxy_mark", translate("Traffic Mark"))
o.rmempty = false
o.default = "0x01"

o = s:option(Flag, "auto_detect_interface", translate("Auto Detect Interface"))
o.default = "1"
o.rmempty = false

o = s:option(TextValue, "bypass_list", translate("Bypass List"))
o.rmempty = true
o.rows = 5
o.cols = 50
o.default = "192.168.0.0/16\n10.0.0.0/8\n172.16.0.0/12\n127.0.0.0/8"
o.description = translate("CIDR ranges that should bypass the proxy (one per line)")

o = s:option(Flag, "redirect_dns", translate("Redirect DNS"))
o.default = "1"
o.rmempty = false
o.description = translate("Redirect DNS queries to Xray for routing")

o = s:option(Flag, "block_dns", translate("Block DNS to ISP"))
o.default = "0"
o.rmempty = false

-- Status section
s2 = m:section(SimpleSection, translate("Proxy Status"), "")
s2.anonymous = true

o = s2:option(DummyValue, "_proxy_status", "")
o.rawhtml = true

local function get_iptables_status()
    local result = {}
    
    -- Check if XRAY chain exists in mangle
    local mangle = luci.sys.exec("iptables -t mangle -L XRAY -n 2>/dev/null | head -5"):gsub("%s+$", "")
    result.mangle = mangle ~= "" and translate("Active") or translate("Not Active")
    
    -- Check if XRAY chain exists in nat
    local nat = luci.sys.exec("iptables -t nat -L XRAY -n 2>/dev/null | head -5"):gsub("%s+$", "")
    result.nat = nat ~= "" and translate("Active") or translate("Not Active")
    
    return result
end

local status = get_iptables_status()
o.default = string.format([[
<div class="cbi-section-table">
    <div class="tr"><div class="td"><strong>]] .. translate("Mangle Rules") .. [[</strong></div><div class="td">%s</div></div>
    <div class="tr"><div class="td"><strong>]] .. translate("NAT Rules") .. [[</strong></div><div class="td">%s</div></div>
</div>
]], status.mangle, status.nat)

return m
