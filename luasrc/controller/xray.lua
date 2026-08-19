module("luci.controller.xray", package.seeall)

function index()
    entry({"admin", "services", "xray"}, alias("admin", "services", "xray", "overview"), _("Xray"), 60)
    entry({"admin", "services", "xray", "overview"}, template("xray/overview"), _("Overview"), 1)
    entry({"admin", "services", "xray", "subscriptions"}, cbi("xray/subscriptions"), _("Subscriptions"), 2)
    entry({"admin", "services", "xray", "servers"}, cbi("xray/servers"), _("Servers"), 3)
    entry({"admin", "services", "xray", "routing"}, cbi("xray/routing"), _("Routing"), 4)
    entry({"admin", "services", "xray", "proxy"}, cbi("xray/proxy"), _("Proxy"), 5)
    entry({"admin", "services", "xray", "settings"}, cbi("xray/settings"), _("Settings"), 6)
    entry({"admin", "services", "xray", "log"}, template("xray/log"), _("Log"), 7)
    
    entry({"admin", "services", "xray", "action"}, call("action_xray"))
    entry({"admin", "services", "xray", "get_status"}, call("get_status"))
    entry({"admin", "services", "xray", "update_subs"}, call("update_subs"))
    entry({"admin", "services", "xray", "update_dat"}, call("update_dat"))
    entry({"admin", "services", "xray", "select_server"}, call("select_server"))
end

function action_xray()
    local action = luci.http.formvalue("action")
    local result = {}
    
    if action == "start" then
        luci.sys.call("/etc/init.d/xray start")
        result.message = "Xray started"
    elseif action == "stop" then
        luci.sys.call("/etc/init.d/xray stop")
        result.message = "Xray stopped"
    elseif action == "restart" then
        luci.sys.call("/etc/init.d/xray restart")
        result.message = "Xray restarted"
    elseif action == "enable" then
        luci.sys.call("uci set xray.global.enabled=1 && uci commit xray")
        result.message = "Xray enabled"
    elseif action == "disable" then
        luci.sys.call("uci set xray.global.enabled=0 && uci commit xray")
        result.message = "Xray disabled"
    end
    
    luci.http.prepare_content("application/json")
    luci.http.write_json(result)
end

function get_status()
    local status = {}
    status.running = luci.sys.call("pidof xray >/dev/null 2>&1") == 0
    status.enabled = luci.model.uci.cursor():get("xray", "global", "enabled") == "1"
    
    local server_count = luci.sys.exec("ls /usr/share/xray/servers/*.json 2>/dev/null | wc -l"):gsub("%s+", "")
    status.server_count = tonumber(server_count) or 0
    
    status.uptime = ""
    if status.running then
        local pid = luci.sys.exec("pidof xray"):gsub("%s+", "")
        if pid ~= "" then
            local uptime = luci.sys.exec(string.format("cat /proc/%s/stat 2>/dev/null | awk '{print $22}'", pid)):gsub("%s+", "")
            if uptime ~= "" then
                local ticks = tonumber(uptime) or 0
                local hz = 100
                local seconds = math.floor(ticks / hz)
                local hours = math.floor(seconds / 3600)
                local mins = math.floor((seconds % 3600) / 60)
                local secs = seconds % 60
                status.uptime = string.format("%02d:%02d:%02d", hours, mins, secs)
            end
        end
    end
    
    luci.http.prepare_content("application/json")
    luci.http.write_json(status)
end

function update_subs()
    luci.http.prepare_content("application/json")
    luci.http.write_json({message = "Updating subscriptions..."})
    
    luci.sys.call("/usr/share/xray/subscribe.sh update >/dev/null 2>&1 &")
end

function update_dat()
    luci.http.prepare_content("application/json")
    luci.http.write_json({message = "Updating DAT files..."})
    
    luci.sys.call("/usr/share/xray/update_dat.sh update >/dev/null 2>&1 &")
end

function select_server()
    local server = luci.http.formvalue("server")
    if server then
        uci:set("xray", "outbound", "tag", server:gsub(".json$", ""))
        uci:commit("xray")
        luci.http.prepare_content("application/json")
        luci.http.write_json({message = "Server selected: " .. server})
    else
        luci.http.status(400, "No server specified")
    end
end
