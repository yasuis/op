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
rm -rf feeds/luci/applications/luci-app-serverchan
rm -rf feeds/luci/applications/luci-app-smartdns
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
git clone --depth=1 https://github.com/esirplayground/luci-app-poweroff package/luci-app-poweroff
git_sparse_clone main https://github.com/Lienol/openwrt-package luci-app-filebrowser luci-app-ssr-mudb-server
git clone https://github.com/sbwml/packages_lang_golang -b 27.x feeds/packages/lang/golang

# 科学上网插件
git clone https://github.com/Openwrt-Passwall/openwrt-passwall-packages package/passwall-packages
git clone https://github.com/Openwrt-Passwall/openwrt-passwall package/passwall-luci
git clone https://github.com/sbwml/openwrt_helloworld package/helloworld
rm -rf package/helloworld/daed package/helloworld/luci-app-daed*

# 拉取 honk 核心与 HonkLoom 面板
rm -rf package/openwrt-honk package/HonkLoom
git clone --depth=1 https://github.com/kenzok8/openwrt-honk package/openwrt-honk
git clone --depth=1 https://github.com/kenzok8/HonkLoom package/HonkLoom
# 修复 HonkLoom Makefile 中 v0.4.1 tag 不存在导致的编译报错
if [ -f package/HonkLoom/deploy/openwrt/Makefile ]; then
  HONKLOOM_REV=$(git -C package/HonkLoom rev-parse HEAD)
  sed -i "s/PKG_SOURCE_VERSION:=.*/PKG_SOURCE_VERSION:=${HONKLOOM_REV}/g" package/HonkLoom/deploy/openwrt/Makefile
  sed -i "s/v0\.4\.1/${HONKLOOM_REV}/g" package/HonkLoom/deploy/openwrt/Makefile
fi

# 移除 daede / daed 对 vmlinux-btf 的虚拟包依赖检查
find package/ feeds/ -name "Makefile" | grep -E "daed|daede" | xargs -r sed -i -E 's/\+?(DAE|DAED)_USE_VMLINUX_BTF:vmlinux-btf//g; s/\+?vmlinux-btf//g'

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
if [ -f "$GITHUB_WORKSPACE/images/bg1.jpg" ]; then
  cp -f "$GITHUB_WORKSPACE/images/bg1.jpg" files/www/luci-static/maofan/background/bg1.jpg
  find package/maofan -type f \( -name "bg*.jpg" -o -name "bg*.png" -o -name "background.*" \) -exec cp -f "$GITHUB_WORKSPACE/images/bg1.jpg" {} \;
fi

# 拉取 Vantage 主题
rm -rf package/luci-theme-vantage
git clone --depth=1 https://github.com/anothaDev/luci-theme-vantage.git package/luci-theme-vantage

# Themes (Argon)
git clone --depth=1 https://github.com/jerrykuku/luci-theme-argon.git package/luci-theme-argon
git clone --depth=1 https://github.com/jerrykuku/luci-app-argon-config.git package/luci-app-argon-config
mkdir -p files/www/luci-static/argon/background
[ -f "$GITHUB_WORKSPACE/images/bg1.jpg" ] && cp -f "$GITHUB_WORKSPACE/images/bg1.jpg" files/www/luci-static/argon/background/bg1.jpg

# msd_lite
git clone --depth=1 https://github.com/ximiTech/luci-app-msd_lite package/luci-app-msd_lite
git clone --depth=1 https://github.com/ximiTech/msd_lite package/msd_lite

# MosDNS
git clone --depth=1 https://github.com/sbwml/luci-app-mosdns -b v5 package/mosdns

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

# x86 型号只显示 CPU 型号
sed -i 's/${g}.*/${a}${b}${c}${d}${e}${f}${hydrid}/g' package/lean/autocore/files/x86/autocore

# Add autocore support for armsr-armv8
sed -i 's/TARGET_rockchip/TARGET_rockchip\|\|TARGET_armsr/g' package/lean/autocore/Makefile

# 修改本地时间格式
sed -i 's/os.date()/os.date("%a %Y-%m-%d %H:%M:%S")/g' package/lean/autocore/files/*/index.htm

# 修改版本号，自动获取北京时间编译日期并加上自定义名称
BUILD_DATE=$(TZ=UTC-8 date "+%Y.%m.%d")
sed -i "s/OpenWrt /yasui build ${BUILD_DATE} @ OpenWrt /g" package/lean/default-settings/files/zzz-default-settings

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

# 添加 netkit 内核模块定义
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
sed -i 's/+kmod-fs-nfs-common-rpcsec//g' package/kernel/linux/modules/fs.mk

# 检查关键目录是否拉取成功（方便在 Actions 日志中核对）
echo "=== Check Custom Packages ==="
ls -la package/openwrt-honk/ package/HonkLoom/ package/maofan/ package/luci-theme-vantage/ 2>/dev/null || true

# 清理临时缓存并重新安装 feeds
rm -rf tmp
./scripts/feeds install -a -p daed -f

# 修复 feeds/packages 中所有 Perl 模块及第三方包版本号含 '+' 导致 apk mkpkg 报错的问题（仅限 VERSION 行，不改动 DEPENDS）
find feeds/packages/lang/perl/ -name "*.mk" -exec sed -i '/VERSION/s/+perl/.perl/g' {} + 2>/dev/null || true
find feeds/ package/ -name "Makefile" -exec grep -l "PKG_VERSION:=.*+" {} + | xargs -r sed -i 's/\(PKG_VERSION:=[^+]*\)+/\1./g'

# 修复 Linux 6.18 / 7.3 内核下 mac80211 backports-6.18.39 的 wiphy_namespace 指针类型不兼容报错
rm -f package/kernel/mac80211/patches/build/999-fix-linux-6.18-wiphy-namespace.patch
sed -i '/Build\/Prepare\/Default/a \	$(SED) '\''s/static const void \*wiphy_namespace/static const struct ns_common *wiphy_namespace/g'\'' $(PKG_BUILD_DIR)/net/wireless/sysfs.c' package/kernel/mac80211/Makefile
sed -i 's/-Werror//g' package/kernel/mac80211/Makefile

# 修复 Linux 7.3 内核下 mt7615/debugfs.c 的 mac_pton 隐式声明报错
if [ -f package/kernel/mt76/Makefile ]; then
  sed -i 's/NOSTDINC_FLAGS="/NOSTDINC_FLAGS="-Wno-error=implicit-function-declaration /g' package/kernel/mt76/Makefile
fi

# 兜底确保内核配置中不开启 MLX5_INFINIBAND，防止与 CX4421A 网卡驱动冲突
for config_file in target/linux/x86/config-*; do
  if [ -f "$config_file" ]; then
    sed -i '/CONFIG_MLX5_INFINIBAND/d' "$config_file"
    echo "# CONFIG_MLX5_INFINIBAND is not set" >> "$config_file"
  fi
done

# 强制选中 daed 与 luci-app-daede（防止被前置 defconfig 清除）
cat >> .config <<EOF
CONFIG_PACKAGE_daed=y
CONFIG_PACKAGE_luci-app-daede=y
CONFIG_PACKAGE_luci-i18n-daede-zh-cn=y
EOF

# 强制选中 honk 核心与 HonkLoom 面板
cat >> .config <<EOF
CONFIG_PACKAGE_honk=y
CONFIG_PACKAGE_luci-app-honk=y
CONFIG_PACKAGE_honkloom=y
CONFIG_PACKAGE_luci-app-honkloom=y
EOF

# 强制选中 MaoFan 与 Vantage 主题及依赖
cat >> .config <<EOF
CONFIG_PACKAGE_maofan-data=y
CONFIG_PACKAGE_maofan-stun=y
CONFIG_PACKAGE_luci-app-maofan=y
CONFIG_PACKAGE_luci-theme-maofan=y
CONFIG_PACKAGE_nlbwmon=y
CONFIG_PACKAGE_luci-theme-vantage=y
CONFIG_PACKAGE_luci-app-vantage=y
CONFIG_PACKAGE_luci-i18n-vantage-zh-cn=y
CONFIG_PACKAGE_luci-i18n-vantage-theme-zh-cn=y
EOF
