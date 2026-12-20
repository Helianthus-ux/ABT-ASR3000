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

# ===== Nikki 与 Tailscale 共存加固 =====
# 说明: nikki 的 TUN 设备名为 nikki, Tailscale 为 tailscale0, 两者设备名不同;
#       nikki 已用独立 fwmark(0x81)/路由表(81), Tailscale 用路由表 52, 路由不冲突;
#       nikki 默认保留网段已含 100.64.0.0/10 (Tailscale 网段), 流量自动绕过代理。
# 加固: 1) 关闭严格配置校验, 避免订阅 listener 类型与代理模式不匹配时核心直接退出;
#       2) 调大 TUN 等待超时 30s -> 60s, 给 Tailscale/网络启动留足时间;
#       3) 确保 reserved_ip 显式包含 100.64.0.0/10 (已默认含, 防止被覆盖)。
NIKKI_CONF=$(find feeds/nikki -name nikki.conf -type f 2>/dev/null | head -n 1)
if [ -n "$NIKKI_CONF" ]; then
    echo "找到 nikki.conf: $NIKKI_CONF"
    # 1) 关闭订阅配置严格校验 (test_profile: 1 -> 0)
    sed -i "s/option 'test_profile' '1'/option 'test_profile' '0'/" "$NIKKI_CONF"
    # 2) TUN 等待超时 30 -> 60 秒
    sed -i "s/option 'tun_timeout' '30'/option 'tun_timeout' '60'/" "$NIKKI_CONF"
    # 3) 确保保留 Tailscale 网段 (若缺失则插入到 reserved_ip 段首行)
    if ! grep -q "reserved_ip' '100.64.0.0/10'" "$NIKKI_CONF"; then
        sed -i "/list 'reserved_ip' '0.0.0.0\/8'/i\\\tlist 'reserved_ip' '100.64.0.0/10'" "$NIKKI_CONF"
    fi
    echo "Nikki 共存加固完成"
else
    echo "警告: 未找到 nikki.conf, 跳过共存加固"
fi
