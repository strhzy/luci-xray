local m, s, o

m = Map("xray", translate("Subscriptions"),
    translate("Manage Xray subscription links. Subscriptions are automatically updated and parsed into server configs."))

s = m:section(TypedSection, "subscription", translate("Subscription List"))
s.anonymous = false
s.addremove = true
s.sortable = true

s.template = "cbi/tblsection"

o = s:option(Flag, "enabled", translate("Enable"))
o.default = "1"
o.rmempty = false

o = s:option(Value, "name", translate("Name"))
o.rmempty = false
o.default = "Subscription"

o = s:option(ListValue, "type", translate("Type"))
o:value("plain", translate("Base64 List"))
o:value("json", translate("JSON Config"))
o:value("auto", translate("Auto Detect"))
o.default = "auto"

o = s:option(Value, "url", translate("URL"))
o.rmempty = false
o.size = 60
o.placeholder = "https://example.com/subscription"

o = s:option(Flag, "auto_update", translate("Auto Update"))
o.default = "0"

o = s:option(ListValue, "update_interval", translate("Update Interval (hours)"))
for i = 1, 168 do
    o:value(i, i .. " " .. translate("hours"))
end
o.default = "24"
o:depends("auto_update", "1")

o = s:option(Value, "filter_keywords", translate("Filter Keywords"))
o.rmempty = true
o.placeholder = translate("Comma separated keywords to filter servers")
o.description = translate("Servers containing these keywords will be excluded")

-- Update button section
s2 = m:section(TypedSection, "subscription", "")
s2.anonymous = true
s2.addremove = false
s2.template = "cbi/nullsection"

o = s2:option(Button, "_update", translate("Update Now"))
o.inputstyle = "apply"
o.rmempty = false
o.onclick = function(self, section)
    luci.sys.call("/usr/share/xray/subscribe.sh update >/dev/null 2>&1 &")
    luci.http.redirect(luci.dispatcher.build_url("admin/services/xray/subscriptions"))
end

return m
