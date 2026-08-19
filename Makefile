include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-xray
PKG_VERSION:=1.0.0
PKG_RELEASE:=1

LUCI_TITLE:=LuCI Support for Xray Proxy
LUCI_PKGARCH:=all

include $(TOPDIR)/feeds/luci/luci.mk

define Package/luci-app-xray/install
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./root/etc/config/xray $(1)/etc/config/xray

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./root/etc/init.d/xray $(1)/etc/init.d/xray

	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./root/etc/uci-defaults/xray $(1)/etc/uci-defaults/xray

	$(INSTALL_DIR) $(1)/usr/share/xray
	$(INSTALL_BIN) ./root/usr/share/xray/subscribe.sh $(1)/usr/share/xray/subscribe.sh
	$(INSTALL_BIN) ./root/usr/share/xray/generate_config.sh $(1)/usr/share/xray/generate_config.sh
	$(INSTALL_BIN) ./root/usr/share/xray/update_dat.sh $(1)/usr/share/xray/update_dat.sh

	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/controller
	$(INSTALL_DATA) ./luasrc/controller/xray.lua $(1)/usr/lib/lua/luci/controller/xray.lua

	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/model/cbi/xray
	$(INSTALL_DATA) ./luasrc/model/cbi/xray/subscriptions.lua $(1)/usr/lib/lua/luci/model/cbi/xray/subscriptions.lua
	$(INSTALL_DATA) ./luasrc/model/cbi/xray/servers.lua $(1)/usr/lib/lua/luci/model/cbi/xray/servers.lua
	$(INSTALL_DATA) ./luasrc/model/cbi/xray/routing.lua $(1)/usr/lib/lua/luci/model/cbi/xray/routing.lua
	$(INSTALL_DATA) ./luasrc/model/cbi/xray/proxy.lua $(1)/usr/lib/lua/luci/model/cbi/xray/proxy.lua
	$(INSTALL_DATA) ./luasrc/model/cbi/xray/settings.lua $(1)/usr/lib/lua/luci/model/cbi/xray/settings.lua

	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/view/xray
	$(INSTALL_DATA) ./luasrc/view/xray/overview.htm $(1)/usr/lib/lua/luci/view/xray/overview.htm
	$(INSTALL_DATA) ./luasrc/view/xray/log.htm $(1)/usr/lib/lua/luci/view/xray/log.htm
endef

define Package/luci-app-xray/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	uci batch <<-EOT
		commit xray
	EOT
}
endef

$(eval $(call luci_install,$(PKG_NAME)))
