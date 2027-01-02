#!/bin/bash
#
# Copyright (c) 2019-2020 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part1.sh
# Description: OpenWrt DIY script part 1 (Before Update feeds)
#

# Uncomment a feed source
#sed -i 's/^#\(.*helloworld\)/\1/' feeds.conf.default

# Add a feed source
#echo 'src-git helloworld https://github.com/fw876/helloworld' >>feeds.conf.default
#git clone https://github.com/gdy666/luci-app-lucky.git package/lucky
#git clone https://github.com/sbwml/luci-app-openlist2 package/openlist
sed -i '1i src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main' feeds.conf.default

# 修复 5.4 源码中已失效的 3rd-eyes feeds (仓库已删除, 404), 切换到 ImmortalWrt 官方 24.10 源
# 6.6 源码本身已使用官方源, 此 sed 对其无影响
sed -i 's|https://github.com/3rd-eyes/packages.git|https://github.com/immortalwrt/packages.git|g; s|https://github.com/3rd-eyes/luci.git|https://github.com/immortalwrt/luci.git|g' feeds.conf.default
