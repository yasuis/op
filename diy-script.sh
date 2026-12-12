#!/bin/bash

cp -f $GITHUB_WORKSPACE/feeds.conf.default feeds.conf.default
rm -rf feeds/helloworld package/feeds/helloworld feeds/smpackage package/feeds/smpackage
./scripts/feeds update -a

# 修改默认IP
sed -i 's/192.168.1.1/192.168.100.1/g' package/base-files/files/bin/config_generate

# 更改默认 Shell 为 zsh
# sed -i 's/\/bin\/ash/\/usr\/bin\/zsh/g' package/base-files/files/etc/passwd

# TTYD 免登录
sed -i 's/\/bin\/login/\/bin\/login -f root/' feeds/packages/utils/ttyd/files/ttyd.config

# 删除ipv6前缀
sed -i 's/auto//' package/base-files/luci2/bin/config_generate

# 移除要替换的包
rm -rf feeds/packages/net/mosdns
rm -rf feeds/packages/net/msd_lite
rm -rf feeds/packages/net/smartdns
rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/luci/themes/luci-theme-argon-mod
rm -rf feeds/luci/applications/luci-app-argon-config
rm -rf feeds/luci/themes/luci-theme-netgear
rm -rf feeds/luci/applications/luci-app-mosdns
rm -rf feeds/luci/applications/luci-app-netdata
rm -rf feeds/luci/applications/luci-app-serverchan
rm -rf feeds/luci/applications/luci-app-smartdns
# rm -rf feeds/packages/helloworld
rm -rf feeds/packages/lang/golang
rm -rf feeds/packages/net/{xray-core,v2ray-geodata,sing-box,chinadns-ng,dns2socks,hysteria,ipt2socks,microsocks,naiveproxy,shadowsocks-rust,shadowsocksr-libev,simple-obfs,tcping,v2ray-plugin,xray-plugin,geoview,shadow-tls,smartdns}
rm -rf feeds/luci/applications/luci-app-passwall
rm -rf feeds/packages/net/daed
rm -rf feeds/packages/net/dae
rm -rf feeds/luci/applications/luci-app-daed
rm -rf feeds/luci/applications/luci-app-dae
rm -rf package/feeds/packages/daed
rm -rf package/feeds/packages/dae
rm -rf package/feeds/luci/luci-app-daed
rm -rf package/feeds/luci/luci-app-dae
rm -rf package/lean/daed
rm -rf package/lean/dae
rm -rf feeds/packages/net/openvswitch
rm -rf feeds/packages/net/ovsd
# rm -rf feeds/packages/utils/dockerd
# rm -rf feeds/packages/utils/docker
# rm -rf feeds/packages/utils/containerd
# rm -rf feeds/packages/utils/runc
# rm -rf feeds/packages/net/ddns-go
rm -rf feeds/smpackage/daed*
rm -rf feeds/smpackage/dae*
rm -rf feeds/smpackage/luci-app-dae*

# Git稀疏克隆，只克隆指定目录到本地
function git_sparse_clone() {
  branch="$1" repourl="$2" && shift 2
  git clone --depth=1 -b $branch --single-branch --filter=blob:none --sparse $repourl
  repodir=$(echo $repourl | awk -F '/' '{print $(NF)}')
  cd $repodir && git sparse-checkout set $@
  mv -f $@ ../package
  cd .. && rm -rf $repodir
}

# 添加额外插件
# git clone --depth=1 https://github.com/kongfl888/luci-app-adguardhome package/luci-app-adguardhome
# git clone --depth=1 -b openwrt-18.06 https://github.com/tty228/luci-app-wechatpush package/luci-app-serverchan
git clone --depth=1 https://github.com/esirplayground/luci-app-poweroff package/luci-app-poweroff
git clone --depth=1 https://github.com/Jason6111/luci-app-netdata package/luci-app-netdata
git_sparse_clone main https://github.com/Lienol/openwrt-package luci-app-filebrowser luci-app-ssr-mudb-server
git clone https://github.com/sbwml/packages_lang_golang -b 27.x feeds/packages/lang/golang

# 科学上网插件
git clone https://github.com/Openwrt-Passwall/openwrt-passwall-packages package/passwall-packages
git clone https://github.com/Openwrt-Passwall/openwrt-passwall package/passwall-luci
git clone https://github.com/sbwml/openwrt_helloworld package/helloworld
rm -rf package/helloworld/daed package/helloworld/luci-app-daed*
# rm -rf package/luci-app-daede
# git clone --depth=1 https://github.com/kenzok8/openwrt-daede.git package/luci-app-daede
# git clone https://github.com/QiuSimons/luci-app-dae package/dae

# 移除 daede / daed 对 vmlinux-btf 的虚拟包依赖检查
find package/ feeds/ -name "Makefile" | grep -E "daed|daede" | xargs sed -i -E 's/\+?(DAE|DAED)_USE_VMLINUX_BTF:vmlinux-btf//g; s/\+?vmlinux-btf//g'
# 启用 Linux 6.7+ 的 Netkit 驱动支持
for config_file in target/linux/rockchip/config-* target/linux/x86/config-*; do
  [ -f "$config_file" ] && echo "CONFIG_NETKIT=y" >> "$config_file"
done

# 拉取 MaoFan 仓库并将 packages/ 下的全部组件复制到 package/maofan/
rm -rf package/luci-theme-maofan package/maofan /tmp/luci-theme-maofan
git clone --depth=1 https://github.com/huladabang/luci-theme-maofan.git /tmp/luci-theme-maofan
mkdir -p package/maofan
cp -rf /tmp/luci-theme-maofan/packages/* package/maofan/
rm -rf /tmp/luci-theme-maofan
# 预置 bg1.jpg 到固件的 maofan 静态目录，并覆盖源码内自带的默认背景图
mkdir -p files/www/luci-static/maofan/background
cp -f $GITHUB_WORKSPACE/images/bg1.jpg files/www/luci-static/maofan/background/bg1.jpg
find package/maofan -type f \( -name "bg*.jpg" -o -name "bg*.png" -o -name "background.*" \) -exec cp -f $GITHUB_WORKSPACE/images/bg1.jpg {} \;

# 拉取 Vantage 主题
rm -rf package/luci-theme-vantage
git clone --depth=1 https://github.com/anothaDev/luci-theme-vantage.git package/luci-theme-vantage
# 写入配置以自动选中 Vantage 主题及其控制面板、中文包
cat >> .config <<EOF
CONFIG_PACKAGE_luci-theme-vantage=y
CONFIG_PACKAGE_luci-app-vantage=y
CONFIG_PACKAGE_luci-i18n-vantage-zh-cn=y
CONFIG_PACKAGE_luci-i18n-vantage-theme-zh-cn=y
EOF

# Themes
git clone --depth=1 https://github.com/jerrykuku/luci-theme-argon.git package/luci-theme-argon
git clone --depth=1 https://github.com/jerrykuku/luci-app-argon-config.git package/luci-app-argon-config
# git clone --depth=1 https://github.com/sbwml/luci-theme-argon.git package/luci-theme-argon
# git clone --depth=1 https://github.com/sbwml/luci-app-argon-config.git package/luci-app-argon-config

# 更改 Argon 主题背景
#cp -f $GITHUB_WORKSPACE/images/bg1.jpg package/luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg
mkdir -p files/www/luci-static/argon/background
cp -f $GITHUB_WORKSPACE/images/bg1.jpg files/www/luci-static/argon/background/bg1.jpg

# SmartDNS
# git clone --depth=1 -b master https://github.com/pymumu/luci-app-smartdns package/luci-app-smartdns
# git clone --depth=1 https://github.com/pymumu/openwrt-smartdns package/smartdns

# msd_lite
git clone --depth=1 https://github.com/ximiTech/luci-app-msd_lite package/luci-app-msd_lite
git clone --depth=1 https://github.com/ximiTech/msd_lite package/msd_lite

# MosDNS
git clone --depth=1 https://github.com/sbwml/luci-app-mosdns -b v5 package/mosdns
# git clone --depth=1 https://github.com/sbwml/luci-app-mosdns package/luci-app-mosdns
# git clone --depth=1 https://github.com/sbwml/v2ray-geodata package/v2ray-geodata

# Alist
# rm -rf feeds/packages/net/alist
# rm -rf feeds/luci/applications/luci-app-alist
# git clone --depth=1 https://github.com/sbwml/packages_lang_golang feeds/packages/lang/golang
# git clone --depth=1 https://github.com/sbwml/luci-app-alist package/alist

# DDNS.to
git_sparse_clone main https://github.com/linkease/nas-packages-luci luci/luci-app-ddnsto
git_sparse_clone master https://github.com/linkease/nas-packages network/services/ddnsto

# iStore
git_sparse_clone main https://github.com/linkease/istore-ui app-store-ui
git_sparse_clone main https://github.com/linkease/istore luci

# 在线用户
git_sparse_clone main https://github.com/haiibo/packages luci-app-onliner
sed -i '$i uci set nlbwmon.@nlbwmon[0].refresh_interval=2s' package/lean/default-settings/files/zzz-default-settings
sed -i '$i uci commit nlbwmon' package/lean/default-settings/files/zzz-default-settings
chmod 755 package/luci-app-onliner/root/usr/share/onliner/setnlbw.sh

# 友善uboot
# sed -i '/^UBOOT_TARGETS := rk3528-evb rk3588-evb/s/^/#/' package/boot/uboot-rk35xx/Makefile

# x86 型号只显示 CPU 型号
sed -i 's/${g}.*/${a}${b}${c}${d}${e}${f}${hydrid}/g' package/lean/autocore/files/x86/autocore

# Add autocore support for armsr-armv8
sed -i 's/TARGET_rockchip/TARGET_rockchip\|\|TARGET_armsr/g' package/lean/autocore/Makefile

# 修改本地时间格式
sed -i 's/os.date()/os.date("%a %Y-%m-%d %H:%M:%S")/g' package/lean/autocore/files/*/index.htm

# 修改版本为编译日期
date_version=$(date +"%y.%m.%d")
sed -i "/DISTRIB_REVISION/c\sed -i \"s/DISTRIB_REVISION='.*'/DISTRIB_REVISION='R${date_version} by yasui  '/g\" /etc/openwrt_release" package/lean/default-settings/files/zzz-default-settings
sed -i "/DISTRIB_DESCRIPTION/c\sed -i \"s/DISTRIB_DESCRIPTION='.*'/DISTRIB_DESCRIPTION='LEDE '/g\" /etc/openwrt_release" package/lean/default-settings/files/zzz-default-settings

# 修复 hostapd 报错
# cp -f $GITHUB_WORKSPACE/script/011-fix-mbo-modules-build.patch package/network/services/hostapd/patches/011-fix-mbo-modules-build.patch

# 修复 armv8 设备 xfsprogs 报错
# sed -i 's/TARGET_CFLAGS.*/TARGET_CFLAGS += -DHAVE_MAP_SYNC -D_LARGEFILE64_SOURCE/g' feeds/packages/utils/xfsprogs/Makefile

# fstools
# rm -rf package/system/fstools
# git clone https://github.com/sbwml/package_system_fstools -b openwrt-24.10 package/system/fstools

# util-linux
# rm -rf package/utils/util-linux
# git clone https://github.com/sbwml/package_utils_util-linux -b openwrt-24.10 package/utils/util-linux

# 修改 Makefile
# find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/..\/..\/luci.mk/$(TOPDIR)\/feeds\/luci\/luci.mk/g' {}
# find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/..\/..\/lang\/golang\/golang-package.mk/$(TOPDIR)\/feeds\/packages\/lang\/golang\/golang-package.mk/g' {}
# find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/PKG_SOURCE_URL:=@GHREPO/PKG_SOURCE_URL:=https:\/\/github.com/g' {}
# find package/*/ -maxdepth 2 -path "*/Makefile" | xargs -i sed -i 's/PKG_SOURCE_URL:=@GHCODELOAD/PKG_SOURCE_URL:=https:\/\/codeload.github.com/g' {}

# 取消所有主题自带的默认主题抢占（防止 argon 等抢占）
find package/luci-theme-*/* -type f -name '*luci-theme-*' -print -exec sed -i '/set luci.main.mediaurlbase/d' {} \;

# 修改 LuCI 默认依赖主题为 maofan
sed -i 's/luci-theme-bootstrap/luci-theme-maofan/g' feeds/luci/collections/luci/Makefile
sed -i 's/luci-theme-bootstrap/luci-theme-maofan/g' feeds/luci/collections/luci-light/Makefile 2>/dev/null || true

# 清理 zzz-default-settings 中原有的主题设置，并在最后强制指定默认主题为 maofan
sed -i '/luci.main.mediaurlbase/d' package/lean/default-settings/files/zzz-default-settings
sed -i '/exit 0/i uci set luci.main.mediaurlbase="/luci-static/maofan"' package/lean/default-settings/files/zzz-default-settings
sed -i '/exit 0/i uci commit luci' package/lean/default-settings/files/zzz-default-settings

# 测试开启bbr3
sed -i '/exit 0/i [ -e /sys/module/tcp_bbr3 ] && echo bbr3 > /proc/sys/net/ipv4/tcp_congestion_control' package/base-files/files/etc/rc.local

# 移除克隆仓库中冲突的 mihomo 变体定义
find package/ feeds/ -name "mihomo-alpha" -exec rm -rf {} + 2>/dev/null || true

# -------------------------------------------------------------------
# 移除旧版损坏的 xtables-addons 并通过 sparse-clone 快速拉取最新版
# -------------------------------------------------------------------
# rm -rf feeds/packages/net/xtables-addons package/feeds/packages/xtables-addons
# git clone --depth=1 --filter=blob:none --sparse https://github.com/openwrt/packages.git /tmp/owrt-pkgs
# cd /tmp/owrt-pkgs && git sparse-checkout set net/xtables-addons
# cd - >/dev/null
# mv -f /tmp/owrt-pkgs/net/xtables-addons feeds/packages/net/
# rm -rf /tmp/owrt-pkgs

cat >> package/kernel/linux/modules/netsupport.mk << 'EOF'

define KernelPackage/netkit
  SUBMENU:=$(NETWORK_SUPPORT_MENU)
  TITLE:=Netkit BPF device support
  KCONFIG:=CONFIG_NETKIT=y
  FILES:=$(LINUX_DIR)/drivers/net/netkit.ko
  AUTOLOAD:=$(call AutoLoad,30,netkit)
endef

$(eval $(call KernelPackage,netkit))
EOF
# 在 .config 中开启该模块
echo "CONFIG_PACKAGE_kmod-netkit=y" >> .config
sed -i 's/+kmod-fs-nfs-common-rpcsec//g' package/kernel/linux/modules/fs.mk

# 关闭生成 profiles.json 概览信息（对 x86 固件刷机和使用无任何影响）
# sed -i '/CONFIG_JSON_OVERVIEW_IMAGE_INFO/d' .config
# echo "# CONFIG_JSON_OVERVIEW_IMAGE_INFO is not set" >> .config

# 双保险：修复 json_overview_image_info.py，强制只取最后 2 行有效输出，忽略前面的警告行
# sed -i 's/\.splitlines()/\.splitlines()[-2:]/g' scripts/json_overview_image_info.py

rm -rf tmp
./scripts/feeds install -a -p daed -f
./scripts/feeds install -a

# 修复 feeds/packages 中所有 Perl 模块及第三方包版本号含 '+' 导致 apk mkpkg 报错的问题
find feeds/packages/lang/perl/ -name "*.mk" -exec sed -i 's/+perl/.perl/g' {} + 2>/dev/null || true
find feeds/ package/ -name "Makefile" -exec grep -l "PKG_VERSION:=.*+" {} + | xargs -r sed -i 's/\(PKG_VERSION:=[^+]*\)+/\1./g'

# 修复 Linux 6.18 / 7.3 内核下 mac80211 backports-6.18.39 的 wiphy_namespace 指针类型不兼容报错
mkdir -p package/kernel/mac80211/patches/build
cat << 'EOF' > package/kernel/mac80211/patches/build/999-fix-linux-6.18-wiphy-namespace.patch
--- a/net/wireless/sysfs.c
+++ b/net/wireless/sysfs.c
@@ -24,7 +24,11 @@ static inline struct cfg80211_registered
 	return container_of(dev, struct cfg80211_registered_device, wiphy.dev);
 }
 
+#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 18, 0)
+static const struct ns_common *wiphy_namespace(const struct device *d)
+#else
 static const void *wiphy_namespace(const struct device *d)
+#endif
 {
 	struct wiphy *wiphy = container_of(d, struct wiphy, dev);
 
EOF
sed -i 's/-Werror//g' package/kernel/mac80211/Makefile

# 强制选中 daed 与 luci-app-daede（防止被前置 defconfig 清除，x86 和 Rockchip 均生效）
cat >> .config <<EOF
CONFIG_PACKAGE_daed=y
CONFIG_PACKAGE_luci-app-daede=y
CONFIG_PACKAGE_luci-i18n-daede-zh-cn=y
EOF

# 强制选中 MaoFan 全部组件及依赖
cat >> .config <<EOF
CONFIG_PACKAGE_maofan-data=y
CONFIG_PACKAGE_maofan-stun=y
CONFIG_PACKAGE_luci-app-maofan=y
CONFIG_PACKAGE_luci-theme-maofan=y
CONFIG_PACKAGE_nlbwmon=y
EOF
