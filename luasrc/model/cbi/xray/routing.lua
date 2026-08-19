local m, s, o

m = Map("xray", translate("Routing & DAT Files"),
    translate("Configure GeoIP and GeoSite DAT files for traffic routing rules."))

s = m:section(TypedSection, "dat", translate("DAT Files"))
s.anonymous = true
s.addremove = false

o = s:option(Flag, "enabled", translate("Enable DAT Routing"))
o.default = "0"
o.rmempty = false

o = s:option(Value, "geoip_url", translate("GeoIP URL"))
o.rmempty = false
o.size = 80
o.default = "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geoip.dat"
o.description = translate("URL to download geoip.dat file. Contains IP ranges by country.")

o = s:option(Value, "geosite_url", translate("GeoSite URL"))
o.rmempty = false
o.size = 80
o.default = "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geosite.dat"
o.description = translate("URL to download geosite.dat file. Contains domains by category.")

o = s:option(Flag, "auto_update", translate("Auto Update DAT"))
o.default = "0"

o = s:option(ListValue, "update_interval", translate("Update Interval (hours)"))
for i = 1, 168 do
    o:value(i, i .. " " .. translate("hours"))
end
o.default = "48"
o:depends("auto_update", "1")

o = s:option(DummyValue, "_dat_path", translate("DAT Path"))
o.rawhtml = true
o.default = "/usr/share/xray"

-- Update button
s2 = m:section(SimpleSection, translate("DAT Status"), "")
s2.anonymous = true

o = s2:option(Button, "_update_dat", translate("Update DAT Now"))
o.inputstyle = "apply"
o.rmempty = false
o.onclick = function(self, section)
    luci.sys.call("/usr/share/xray/update_dat.sh update >/dev/null 2>&1 &")
    luci.http.redirect(luci.dispatcher.build_url("admin/services/xray/routing"))
end

-- Routing rules info
s3 = m:section(SimpleSection, translate("Routing Behavior"), "")
s3.anonymous = true

o = s3:option(DummyValue, "_routing_info", "")
o.rawhtml = true
o.default = [[
<div class="cbi-section-descr">
    <h4>]] .. translate("How routing works") .. [[</h4>
    <p><strong>]] .. translate("Proxy:") .. [[</strong>]] .. translate("Traffic matching geosite:geolocation-!cn and geoip:!cn") .. [[</p>
    <p><strong>]] .. translate("Direct:") .. [[</strong>]] .. translate("Traffic matching geosite:cn, geosite:private, and geoip:cn") .. [[</p>
    <p><strong>]] .. translate("Block:") .. [[</strong>]] .. translate("Traffic matching geoip:private and geoip:cn (banned)") .. [[</p>
    <p><strong>]] .. translate("DNS Routing:") .. [[</strong>]] .. translate("DNS queries follow the same routing rules") .. [[</p>
</div>
]]

return m
