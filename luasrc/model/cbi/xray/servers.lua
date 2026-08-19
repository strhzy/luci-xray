local m, s, o

m = Map("xray", translate("Server List"),
    translate("Detected servers from subscriptions. Select the server to use."))

-- Read detected servers
local servers = {}
local server_dir = "/usr/share/xray/servers"
local cmd = io.popen('ls "' .. server_dir .. '"/*.json 2>/dev/null')
if cmd then
    local i = 0
    for line in cmd:lines() do
        i = i + 1
        local f = io.open(line, "r")
        if f then
            local content = f:read("*all")
            f:close()
            
            local name = content:match('"name"%s*:%s*"([^"]*)"') or ("Server " .. i)
            local addr = content:match('"address"%s*:%s*"([^"]*)"') or ""
            local port = content:match('"port"%s*:%s*(%d+)') or ""
            local proto = content:match('"protocol"%s*:%s*"([^"]*)"') or ""
            local file = line:match("([^/]+)$")
            
            table.insert(servers, {
                name = name,
                address = addr,
                port = port,
                protocol = proto,
                file = file
            })
        end
    end
    cmd:close()
end

-- Server display section
s = m:section(TypedSection, "xray_server", translate("Available Servers"))
s.anonymous = true
s.addremove = false

if #servers == 0 then
    o = s:option(DummyValue, "_no_servers", "")
    o.rawhtml = true
    o.default = '<div class="alert alert-warning">' .. translate("No servers found. Add a subscription first.") .. '</div>'
end

o = s:option(ListValue, "_server", translate("Select Server"))
for _, srv in ipairs(servers) do
    o:value(srv.file, srv.protocol .. " - " .. srv.name .. " (" .. srv.address .. ":" .. srv.port .. ")")
end
o.default = "1"

-- Server details display
s2 = m:section(SimpleSection, translate("Server Details"))
s2.anonymous = true

if #servers > 0 then
    local html = '<table class="cbi-section-table">'
    html = html .. '<tr><th>' .. translate("Name") .. '</th><th>' .. translate("Address") .. '</th><th>' .. translate("Port") .. '</th><th>' .. translate("Protocol") .. '</th></tr>'
    
    for _, srv in ipairs(servers) do
        html = html .. '<tr><td>' .. luci.util.htmlencode(srv.name) .. '</td>'
        html = html .. '<td>' .. luci.util.htmlencode(srv.address) .. '</td>'
        html = html .. '<td>' .. luci.util.htmlencode(srv.port) .. '</td>'
        html = html .. '<td>' .. luci.util.htmlencode(srv.protocol) .. '</td></tr>'
    end
    
    html = html .. '</table>'
    
    o = s2:option(DummyValue, "_details", "")
    o.rawhtml = true
    o.default = html
end

return m
