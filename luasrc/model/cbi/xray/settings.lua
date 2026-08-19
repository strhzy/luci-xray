local m, s, o

m = Map("xray", translate("Settings"),
    translate("General Xray settings."))

-- Global settings
s = m:section(TypedSection, "global", translate("General Settings"))
s.anonymous = true
s.addremove = false

o = s:option(Flag, "enabled", translate("Enable Xray"))
o.default = "0"
o.rmempty = false
o.description = translate("Enable or disable Xray service")

o = s:section(TypedSection, "global", translate("Logging"))
s.anonymous = true
s.addremove = false

o = s:option(ListValue, "log_level", translate("Log Level"))
o:value("debug", translate("Debug"))
o:value("info", translate("Info"))
o:value("warning", translate("Warning"))
o:value("error", translate("Error"))
o:value("none", translate("None"))
o.default = "warning"

o = s:option(Flag, "access_log", translate("Enable Access Log"))
o.default = "0"

o = s:option(Flag, "error_log", translate("Enable Error Log"))
o.default = "1"

o = s:option(Value, "log_path", translate("Log Path"))
o.default = "/var/log/xray"
o.rmempty = false

-- DNS settings
s = m:section(TypedSection, "dns", translate("DNS Settings"))
s.anonymous = true
s.addremove = false

o = s:option(Flag, "enabled", translate("Enable Custom DNS"))
o.default = "0"
o.rmempty = false

o = s:option(Value, "listen_ip", translate("DNS Listen IP"))
o.default = "127.0.0.1"
o.rmempty = false

o = s:option(Value, "listen_port", translate("DNS Listen Port"))
o.default = "1053"
o.rmempty = false
o.datatype = "port"

o = s:option(Value, "client_subdomain", translate("DNS Provider"))
o.default = "dns.google"
o.rmempty = false
o.description = translate("DoH provider domain (e.g., dns.google, dns.cloudflare.com)")

o = s:option(ListValue, "query_strategy", translate("Query Strategy"))
o:value("UseIP", translate("Use IP"))
o:value("UseIPv4", translate("Use IPv4"))
o:value("UseIPv6", translate("Use IPv6"))
o.default = "UseIP"

o = s:option(Flag, "disable_cache", translate("Disable DNS Cache"))
o.default = "0"

return m
