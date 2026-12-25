# SPDX-License-Identifier: GPL-2.0-only
#
# 把 OpenClash 官方预编译的 Clash.Meta (mihomo) aarch64 核心直接打进固件，
# 安装到 /etc/openclash/core/clash_meta —— 与 luci-app-openclash 预期路径一致，
# 路由器首次启动 OpenClash 时无需联网下载核心。
#
# 上游文件：https://github.com/vernesong/OpenClash/tree/core/master/meta
# 更新方法：把 PKG_VERSION / PKG_HASH 换成同一目录下 checksums.txt 中
#           clash-linux-arm64.tar.gz 对应的新值即可。
#
# 说明：该二进制是 ELF 64-bit ARM aarch64 静态链接（不依赖 glibc/musl），
#       RTL9617C（Cortex-A55, aarch64）可直接运行。

include $(TOPDIR)/rules.mk

PKG_NAME:=openclash-core-meta
PKG_VERSION:=2026.10.12
PKG_RELEASE:=1

PKG_SOURCE:=clash-linux-arm64.tar.gz
PKG_SOURCE_URL:=https://raw.githubusercontent.com/vernesong/OpenClash/core/master/meta
PKG_HASH:=aae510c46001b8784b1480be94c3c740db9b387e5419604abaafa4189cd99c6d

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)

include $(INCLUDE_DIR)/package.mk

define Package/openclash-core-meta
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Prebuilt Clash Meta (mihomo) core for OpenClash (linux-arm64)
  DEPENDS:=+luci-app-openclash
  PKGARCH:=all
endef

define Package/openclash-core-meta/description
  Prebuilt Clash Meta (mihomo) core for OpenClash (aarch64 static binary),
  installed at /etc/openclash/core/clash_meta so OpenClash can start offline.
endef

# 核心二进制随固件安装，不需要在 sysupgrade 时当配置文件备份
define Package/openclash-core-meta/conffiles
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	tar -xzf $(DL_DIR)/$(PKG_SOURCE) -C $(PKG_BUILD_DIR)/
endef

define Build/Configure
endef

define Build/Compile
endef

define Package/openclash-core-meta/install
	$(INSTALL_DIR) $(1)/etc/openclash/core
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/clash $(1)/etc/openclash/core/clash_meta
endef

$(eval $(call BuildPackage,openclash-core-meta))