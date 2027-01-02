#!/bin/bash
#
# Copyright (c) 2019-2020 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#

# Modify login IP
# sed -i 's/192.168.6.1/192.168.10.1/g' package/base-files/files/bin/config_generate

# Modify default SSID
sed -i "s/ImmortalWrt-2.4G/asr3000-2.4G/g" package/mtk/applications/mtwifi-cfg/files/mtwifi.sh
sed -i "s/ImmortalWrt-5G/ASR3000-5G/g" package/mtk/applications/mtwifi-cfg/files/mtwifi.sh

# Modify ppp-down, add sleep 3. my source code is change, no need this
# sed -i '$a\\sleep 3' package/network/services/ppp/files/lib/netifd/ppp-down

# Insert two lines before the last line in 99-default-settings-chinese. For Modify opkg url, change mt7981 to filogic, del lines inlude passwall.
sed -i '/^exit 0$/i sed -i "s,mt7981,filogic,g" "package/base-files/files/etc/opkg/distfeeds.conf"\nsed -i '\''/passwall/d'\'' "package/base-files/files/etc/opkg/distfeeds.conf"' package/emortal/default-settings/files/99-default-settings-chinese

# 固件版本名称自定义
# sed -i "s/DISTRIB_DESCRIPTION=.*/DISTRIB_DESCRIPTION='ImmortalWrt By 3rd-eyes $(date +"%Y%m%d")'/g" package/base-files/files/etc/openwrt_release

# ===== 修复 Momo 核心无法启动 =====
# 根因: momo.init 的 start()/stop() 直接执行
#       grep -q "#momo" "/etc/crontabs/root" 以及 echo >> "/etc/crontabs/root",
#       而 OpenWrt 默认没有 /etc/crontabs/root 文件, 导致 grep 报
#       "No such file or directory", init 脚本执行失败 -> rpcd 超时 -> 核心起不来。
# 修复 1: 在固件 rootfs 中预置空的 /etc/crontabs/root, 从源头消除报错
#         (同时满足 luci-app-autoreboot 定时重启对 crontab 的依赖)。
mkdir -p package/base-files/files/etc/crontabs
[ -f package/base-files/files/etc/crontabs/root ] || touch package/base-files/files/etc/crontabs/root

# 修复 2: 给 momo.init 的 grep 加 2>/dev/null 容错, 即使文件被手动删除也不会中断启动。
MOMO_INIT=$(find feeds/momo -name momo.init -type f 2>/dev/null | head -n 1)
if [ -n "$MOMO_INIT" ]; then
    echo "修复 momo.init: $MOMO_INIT"
    sed -i 's|grep -q "#momo" "/etc/crontabs/root"|grep -q "#momo" "/etc/crontabs/root" 2>/dev/null|g' "$MOMO_INIT"
fi

# 加固: 关闭订阅配置严格校验 (避免订阅结构不匹配时核心退出);
#       调大 TUN 等待超时 30s -> 60s (给网络/TUN 设备启动留足时间)。
MOMO_CONF=$(find feeds/momo -name momo.conf -type f 2>/dev/null | head -n 1)
if [ -n "$MOMO_CONF" ]; then
    echo "调整 momo.conf: $MOMO_CONF"
    sed -i "s/option 'test_profile' '1'/option 'test_profile' '0'/" "$MOMO_CONF"
    sed -i "s/option 'tun_timeout' '30'/option 'tun_timeout' '60'/" "$MOMO_CONF"
fi

# ===== 定时重启默认计划 (luci-app-autoreboot) =====
# 官方默认 enabled=0 / week=0(仅周日) / hour=2, 这里预设为每天凌晨 04:00 自动重启,
# 刷机后即可生效; 用户可在 LuCI「系统 → 定时重启」随时改时间、加计划或关闭。
AUTOREBOOT_CONF=$(find feeds/luci -path '*luci-app-autoreboot*' -name autoreboot -type f 2>/dev/null | head -n 1)
if [ -n "$AUTOREBOOT_CONF" ]; then
    echo "配置定时重启默认计划: $AUTOREBOOT_CONF"
    sed -i "s/option enabled '0'/option enabled '1'/" "$AUTOREBOOT_CONF"
    sed -i "s/option week '0'/option week '*'/" "$AUTOREBOOT_CONF"
    sed -i "s/option hour '2'/option hour '4'/" "$AUTOREBOOT_CONF"
else
    echo "警告: 未找到 luci-app-autoreboot 默认配置, 跳过预设"
fi

# ===== 确保 cron 服务开机自启 =====
# luci-app-autoreboot 通过 crontab 写入重启计划, 但 OpenWrt 默认未启用 crond,
# 且 crond 在 /etc/crontabs/ 为空时不启动 (上方已预置 /etc/crontabs/root)。
mkdir -p package/base-files/files/etc/uci-defaults
cat > package/base-files/files/etc/uci-defaults/99-enable-cron <<'EOF'
#!/bin/sh
/etc/init.d/cron enable
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/99-enable-cron
