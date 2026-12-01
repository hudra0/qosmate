include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-qosmate
PKG_VERSION:=1.9.0
PKG_RELEASE:=1
PKG_SOURCE_URL:=https://codeload.github.com/hudra0/luci-app-qosmate/tar.gz
PKG_SOURCE_URL_FILE:=f37bc15498f7cbe3cd2cb912d1133551c9a5a738
PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION).tar.gz
PKG_HASH:=a4877668c0029a6d5da59d5f748ff203ee540b3e61d36955afff98e7e4c1dd79
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_SOURCE_URL_FILE)
PKG_LICENSE:=GPL-3.0-or-later
PKG_LICENSE_FILES:=LICENSE

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-qosmate
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=LuCI interface for QoSmate
  PKGARCH:=all
  URL:=https://github.com/hudra0/luci-app-qosmate
  DEPENDS:=+qosmate +luci-base +luci-lib-jsonc +lua +jq
endef

define Build/Compile
endef

define Package/luci-app-qosmate/install
	$(INSTALL_DIR) $(1)/www/luci-static/resources/view/qosmate $(1)/usr/share/luci/menu.d $(1)/usr/share/rpcd/acl.d $(1)/usr/libexec/rpcd
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/htdocs/luci-static/resources/view/*.js $(1)/www/luci-static/resources/view/qosmate/
	$(SED) 's/@PKG_VERSION@/$(PKG_VERSION)-r$(PKG_RELEASE)/g' $(1)/www/luci-static/resources/view/qosmate/settings.js
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/root/usr/share/luci/menu.d/luci-app-qosmate.json $(1)/usr/share/luci/menu.d/
	$(INSTALL_DATA) ./files/luci-app-qosmate.json $(1)/usr/share/rpcd/acl.d/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/root/usr/libexec/rpcd/luci.qosmate $(PKG_BUILD_DIR)/root/usr/libexec/rpcd/luci.qosmate_stats $(1)/usr/libexec/rpcd/
endef

define Package/luci-app-qosmate/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || /etc/init.d/rpcd reload
endef

define Package/luci-app-qosmate/postrm
#!/bin/sh
if [ -z "$${IPKG_INSTROOT}" ] && [ -x /etc/init.d/rpcd ]; then
	rm -f /tmp/luci-indexcache.*
	/etc/init.d/rpcd reload
fi
endef

$(eval $(call BuildPackage,luci-app-qosmate))
