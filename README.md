# ABT-ASR3000 固件（ImmortalWrt 24.10）

基于 [237（padavanonly）](https://github.com/padavanonly/immortalwrt-mt798x-6.6) 闭源 MTK 驱动源码编译的 **ABT-ASR3000**（联发科 MT7981 / WiFi 6）路由器固件，提供 **5.4 与 6.6 两种内核版本**。使用 [P3TERX Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt) 云编译模板，由 GitHub Actions 自动构建。

> 个人自用编译固件，刷机有风险，请自备救砖手段（U-Boot / TFTP）。

---

## 固件特性

- **MTK 闭源驱动**：`kmod-mt_wifi` + `mtwifi-cfg` + `TurboACC` + `EqOS` + `MTK QoS`，充分发挥 MT7981 的硬件加速与 WiFi 性能（即俗称的"237 大功率固件"精髓）。
- **双内核版本**：6.6 用上游主线、5.4 用作者专门调校的 MTK 分支，按需选择。
- **透明代理**：集成 **mihomo（nikki）**——原 OpenWrt-mihomo 项目的官方延续，内核为 mihomo-meta/alpha。
- **应用过滤**：集成 **OpenAppFilter（OAF）**，可按应用管控上网行为。
- **实用工具**：集成 WOL 网络唤醒、ttyd 网页终端、KMS 激活服务器（vlmcsd）。
- **VPN**：集成 Tailscale（官方主程序 + asvow 图形界面），并已与 Nikki 做共存隔离。
- **纯净**：已移除 Passwall、OpenClash，无冗余插件。

---

## 两个版本对比

| 维度 | 6.6 内核 | 5.4 内核 |
|---|---|---|
| Linux 内核 | 6.6 | 5.4 |
| 目标平台 | `mediatek/filogic` | `mediatek/mt7981` |
| 源码分支 | 237 官方 `openwrt-24.10-6.6` | 作者 fork 的 `bump-mtk-test` |
| 设备 / 架构 | `abt_asr3000` / `aarch64_cortex-a53` | 同左 |
| 工具链 | GCC 13.3 / binutils 2.42 / musl | 相同 |
| 主题 | Argon + Bootstrap | Bootstrap |
| 独有功能 | 标准 UPnP、CAKE 队列调度、MT7981 硬件加密加速、完整引导固件/U-Boot、initramfs XZ 压缩 + 160MB rootfs | WOL 网络唤醒、MTK 定制版 UPnP、双频 band steering、iperf3 测速、完整 tc 工具 |
| 适合人群 | 想要更接近上游主线、界面更好看、分区规划规整 | 看重 MTK 驱动成熟度与本地化调校、需要 WOL / 双频切换 |

两版均已包含 mihomo（nikki）、Tailscale、OpenAppFilter、WOL、ttyd、KMS，基础网络组件（dnsmasq-full、firewall4、nftables）一致。

---

## 功能清单

| 类别 | 组件 |
|---|---|
| 代理 | `nikki` + `luci-app-nikki` + 中文语言包（mihomo 内核） |
| VPN | `tailscale` + `luci-app-tailscale`（asvow 图形界面） |
| 实用工具 | `luci-app-wol` + `etherwake`（WOL）、`ttyd` + `luci-app-ttyd`、`vlmcsd` + `luci-app-vlmcsd`（KMS） |
| 应用过滤 | `appfilter` + `kmod-oaf` + `luci-app-oaf` |
| MTK 优化 | `kmod-mt_wifi`、`mtwifi-cfg`、`luci-app-turboacc-mtk`、`eqos-mtk`、`mtkhqos` |
| 基础网络 | `dnsmasq-full`、`firewall4`、`nftables`、UPnP、IPv6 |
| 其他 | 流量监控、磁盘管理、包管理、防火墙 |

**已移除**：Passwall、OpenClash（相关 feed 注入与核心库替换逻辑均已删除）。

---

## 默认设置

- 管理地址：`http://192.168.1.1`（默认无密码）
- WiFi 名称：`asr3000-2.4G` / `ASR3000-5G`
- opkg 源：指向 vsean 镜像，已适配 filogic 并移除 passwall 相关行

---

## 下载固件

固件发布在 [Releases](https://github.com/Helianthus-ux/ABT-ASR3000/releases)，每个版本包含三种镜像：

| 镜像 | 用途 |
|---|---|
| `*-squashfs-factory.bin` | **U-Boot / TFTP 首次刷入**、从原厂固件刷入 |
| `*-squashfs-sysupgrade.bin` | **系统内升级**（从已有 OpenWrt/ImmortalWrt 升级） |
| `*-initramfs-kernel.bin` | 内存运行版，用于首次验证或救砖 |

> ⚠️ 刷机前务必用 `sha256sums` 校验文件完整性，并根据当前系统选对镜像类型——**U-Boot 刷 factory.bin，系统内升级才用 sysupgrade.bin，切勿弄反**。

---

## 刷机与使用注意

### 1. 跨固件升级不要保留配置
从不同作者/不同内核的固件升级时，**务必取消勾选"保留配置"**（命令行用 `sysupgrade -n 固件.bin`）。保留旧配置会导致网桥/DHCP/无线规则冲突，出现"5G 消失、WiFi 连上拿不到 IP、进不了后台"等问题。

### 2. OpenAppFilter 需关闭硬件加速
OAF 基于 `nf_conntrack mark` 做流量识别，与硬件 NAT / FLOW 加速、MTK QoS 冲突。刷好带 OAF 的固件进后台后，请先：
- **网络 → TurboACC 网络加速**：关闭"软件/硬件 NAT 加速"与"FLOW 加速"；
- 关闭 `mtkhqos`（MTK QoS）；
- 再到 **服务 → 应用过滤（OAF）** 配置规则。

否则会出现"插件装了但不生效"。

### 3. Tailscale 与 Nikki 共存

本固件已针对两者做了隔离，正常情况下可同时运行、互不干扰：

- **TUN 设备不同**：Tailscale 用 `tailscale0`，Nikki 用 `nikki`，不争抢设备；
- **路由表隔离**：Nikki 用 fwmark `0x81` + 路由表 81（并强制 `auto-route=false`），Tailscale 用路由表 52，互不覆盖默认路由；
- **网段绕过**：Nikki 的保留 IP 已包含 Tailscale 的 `100.64.0.0/10`，该网段流量不进代理；
- **启动容错**：编译期已关闭 Nikki 的严格配置校验并把 TUN 等待超时调到 60 秒，避免导入订阅后因 listener 类型不匹配或启动竞争导致核心起不来。

若手动调整导致异常，可记住排障顺序：先看 `logread | grep -iE 'nikki|tailscale'`，确认两个 TUN 设备都在（`ip link`），再查 `ip rule` 里 80/81/52 三张表是否都在。

### 4. WiFi 指示灯不亮
部分固件默认 LED 触发器绑定的是开源驱动接口（`phy0-ap0` / `phy1-ap0`），而本固件用 MTK 闭源驱动，实际接口为 `ra0`（2.4G）/ `rax0`（5G），导致灯不亮。**这不影响 WiFi 功能**。如需点亮，SSH 登录后执行：

```sh
uci set system.led_wlan2g.dev='ra0'
uci set system.led_wlan5g.dev='rax0'
uci commit system
/etc/init.d/led restart
```

（段名以 `uci show system | grep led` 实际显示为准，或在 LuCI **系统 → LED 配置** 中修改。）

---

## 自行编译

1. Fork 本仓库，基于 `openwrt-24.10` 分支修改：
   - `configs/*.config`：勾选/取消软件包；
   - `scripts/diy-part1.sh`：feeds 注入（nikki）；
   - `scripts/diy-part2.sh`：默认 SSID、opkg 源；
   - `.github/workflows/*.yml`：feeds 安装阶段克隆 OpenAppFilter 源码。
2. 新建仓库需先开启 Release 写权限：**Settings → Actions → General → Workflow permissions → Read and write permissions**（工作流内也已显式声明 `permissions: contents: write`）。
3. 在 Actions 页面手动触发 `workflow_dispatch`，约 1.5～3 小时后固件自动发布到 Releases。

---

## 来源与致谢

- 源码：[padavanonly/immortalwrt-mt798x-6.6](https://github.com/padavanonly/immortalwrt-mt798x-6.6)
- 编译模板：[P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt) · [中文教程](https://p3terx.com/archives/build-openwrt-with-github-actions.html)
- 插件：[nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) · [destan19/OpenAppFilter](https://github.com/destan19/OpenAppFilter)
