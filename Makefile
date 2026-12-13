include $(TOPDIR)/rules.mk

PKG_NAME:=qosmate
PKG_VERSION:=1.10.0
PKG_RELEASE:=1

PKG_MAINTAINER:=Markus Hütter <mh@hudra.net>
PKG_LICENSE:=GPL-3.0-or-later

include $(INCLUDE_DIR)/package.mk

define Package/qosmate
  SECTION:=net
  CATEGORY:=Base system
  TITLE:=QoSmate - Quality of Service management tool
  PKGARCH:=all
  DEPENDS:=+firewall4 +kmod-sched +ip-full +kmod-veth +tc-full +kmod-netem +kmod-sched-ctinfo +kmod-ifb +kmod-sched-cake +kmod-sched-red +coreutils-sleep
endef

define Package/qosmate/description
  QoSmate is a Quality of Service management tool for OpenWrt
endef

define Build/Prepare
endef

define Build/Compile
endef

define Package/qosmate/conffiles
/etc/config/qosmate
/etc/apk/keys/qosmate.pem
/etc/qosmate.d/custom_rules.nft
/etc/qosmate.d/inline_dscptag.nft
/etc/qosmate.d/autorate_hourly.csv
endef

define Package/qosmate/install
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_DIR) $(1)/usr/lib/qosmate
	$(INSTALL_DIR) $(1)/usr/lib/tc
	$(INSTALL_DIR) $(1)/usr/share/qosmate
	$(INSTALL_BIN) ./etc/qosmate.sh ./etc/qosmate-autorate.sh $(1)/usr/lib/qosmate/
	$(INSTALL_DATA) ./etc/qosmate-autorate-tc.sh ./usr/lib/qosmate/qosmate-lib-*.sh $(1)/usr/lib/qosmate/
	$(INSTALL_BIN) ./etc/init.d/qosmate ./etc/init.d/qosmate-autorate $(1)/etc/init.d/
	sed -i 's/^VERSION=.*/VERSION="$(PKG_VERSION)-r$(PKG_RELEASE)"/; s/^UPD_CHANNEL=.*/UPD_CHANNEL="package"/' $(1)/etc/init.d/qosmate
	$(INSTALL_DATA) ./etc/hotplug.d/iface/13-qosmateHotplug $(1)/etc/hotplug.d/iface/
	$(INSTALL_DATA) ./etc/uci-defaults/90-qosmate-package $(1)/etc/uci-defaults/
	$(INSTALL_CONF) ./etc/config/qosmate $(1)/etc/config/
	sed -i "/^config global /,/^config settings /s/option enabled '1'/option enabled '0'/" $(1)/etc/config/qosmate
	$(INSTALL_DATA) $(1)/etc/config/qosmate $(1)/usr/share/qosmate/qosmate-defaults
	$(INSTALL_DATA) ./usr/lib/tc/*.dist $(1)/usr/lib/tc/
endef

$(eval $(call BuildPackage,qosmate))
