# ABT-ASR3000 固件（ImmortalWrt 24.10）

基于 [237（padavanonly）](https://github.com/padavanonly/immortalwrt-mt798x-6.6) 闭源 MTK 驱动源码编译的 **ABT-ASR3000**（联发科 MT7981 / WiFi 6）路由器固件，提供 **5.4 与 6.6 两种内核版本**。使用 [P3TERX Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt) 云编译模板，由 GitHub Actions 自动构建。

> 个人自用编译固件，刷机有风险，请自备救砖手段（U-Boot / TFTP）。

---

## 固件特性

- **MTK 闭源驱动**：`kmod-mt_wifi` + `mtwifi-cfg` + `TurboACC` + `EqOS` + `MTK QoS`，充分发挥 MT7981 的硬件加速与 WiFi 性能（即俗称的"237 大功率固件"精髓）。
- **双内核版本**：6.6 用上游主线、5.4 用作者专门调校的 MTK 分支，按需选择。
- **透明代理**：集成 **Momo**（`sing-box` 内核，Nikki 同作者的轻量级方案，原生适配 24.10 / fw4）。
- **应用过滤**：集成 **OpenAppFilter（OAF）**，可按应用管控上网行为。
- **实用工具**：集成 WOL 网络唤醒、ttyd 网页终端、KMS 激活服务器（vlmcsd）、定时重启（LuCI 图形化配置）。
- **纯净**：已移除 Passwall、OpenClash、Tailscale，无冗余插件。

---

## 两个版本对比

| 维度       | 6.6 内核                                                                       | 5.4 内核                                                    |
| -------- | ---------------------------------------------------------------------------- | --------------------------------------------------------- |
| Linux 内核 | 6.6                                                                          | 5.4                                                       |
| 目标平台     | `mediatek/filogic`                                                           | `mediatek/mt7981`                                         |
| 源码分支     | 237 官方 `openwrt-24.10-6.6`                                                   | 作者 fork 的 `bump-mtk-test`                                 |
| 设备 / 架构  | `abt_asr3000` / `aarch64_cortex-a53`                                         | 同左                                                        |
| 工具链      | GCC 13.3 / binutils 2.42 / musl                                              | 相同                                                        |
| 主题       | Argon + Bootstrap                                                            | Bootstrap                                                 |
| 独有功能     | 标准 UPnP、CAKE 队列调度、MT7981 硬件加密加速、完整引导固件/U-Boot、initramfs XZ 压缩 + 160MB rootfs | WOL 网络唤醒、MTK 定制版 UPnP、双频 band steering、iperf3 测速、完整 tc 工具 |
| 适合人群     | 想要更接近上游主线、界面更好看、分区规划规整                                                       | 看重 MTK 驱动成熟度与本地化调校、需要 WOL / 双频切换                          |

两版均已包含 Momo（sing-box）、OpenAppFilter、WOL、ttyd、KMS、定时重启，基础网络组件（dnsmasq-full、firewall4、nftables）一致。

---

## 功能清单

| 类别     | 组件                                                                                           |
| ------ | -------------------------------------------------------------------------------------------- |
| 代理     | `sing-box` + `momo` + `luci-app-momo` + 中文语言包（sing-box 内核）                                     |
| 实用工具   | `luci-app-wol` + `etherwake`（WOL）、`ttyd` + `luci-app-ttyd`、`vlmcsd` + `luci-app-vlmcsd`（KMS）、`luci-app-autoreboot`（定时重启） |
| 应用过滤   | `appfilter` + `kmod-oaf` + `luci-app-oaf`                                                    |
| MTK 优化 | `kmod-mt_wifi`、`mtwifi-cfg`、`luci-app-turboacc-mtk`、`eqos-mtk`、`mtkhqos`                     |
| 基础网络   | `dnsmasq-full`、`firewall4`、`nftables`、UPnP、IPv6                                              |
| 其他     | 流量监控、磁盘管理、包管理、防火墙                                                                            |

**已移除**：Passwall、OpenClash、Tailscale、Nikki / mihomo（已由 Momo + sing-box 替代）。

---

## 默认设置

- 管理地址：`http://192.168.1.1`（默认无密码）
- WiFi 名称：`asr3000-2.4G` / `ASR3000-5G`
- opkg 源：指向 vsean 镜像，已适配 filogic 并移除 passwall 相关行
- 定时重启：默认**每天凌晨 04:00** 自动重启（`cron` 已开机自启）

---

## 下载固件

固件发布在 [Releases](https://github.com/Helianthus-ux/ABT-ASR3000/releases)，每个版本包含三种镜像：

| 镜像                          | 用途                                    |
| --------------------------- | ------------------------------------- |
| `*-squashfs-factory.bin`    | **U-Boot / TFTP 首次刷入**、从原厂固件刷入        |
| `*-squashfs-sysupgrade.bin` | **系统内升级**（从已有 OpenWrt/ImmortalWrt 升级） |
| `*-initramfs-kernel.bin`    | 内存运行版，用于首次验证或救砖                       |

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

### 3. Momo 核心启动说明与订阅格式

本固件已修复 Momo 核心无法启动的问题。根因是 `momo.init` 在启动时会读写 `/etc/crontabs/root`（用于定时重启与日志清理），而 OpenWrt 默认不存在该文件，导致 `grep: /etc/crontabs/root: No such file or directory`、`Command failed: Not found`，进而 rpcd 调用超时、核心无法启动。

编译期已做三处修复与加固：

- 在固件 rootfs 预置空的 `/etc/crontabs/root`，从源头消除报错；
- 给 `momo.init` 中的 `grep` 加 `2>/dev/null` 容错，即使文件被手动删除也不中断启动；
- 关闭订阅配置严格校验、把 TUN 等待超时从 30 秒调到 60 秒，避免订阅结构不匹配或启动较慢导致失败。

> **订阅格式提醒**：Momo 使用 **sing-box** 内核，需导入 sing-box JSON 配置或支持 `provider` 字段的订阅，**不直接兼容 Clash/Mihomo YAML 订阅**。若机场只提供 Clash 订阅，请先转换为 sing-box 格式或在 **服务 → Momo** 中手动编辑配置。

若仍异常，排障顺序：`logread | grep -iE 'momo|sing-box|error'`，确认 `/usr/bin/sing-box` 可执行，再查 `ip link`（应有 `momo` 相关 TUN 设备）与 `ip rule`（应有 80/81 路由表）。

### 4. WiFi 指示灯不亮

部分固件默认 LED 触发器绑定的是开源驱动接口（`phy0-ap0` / `phy1-ap0`），而本固件用 MTK 闭源驱动，实际接口为 `ra0`（2.4G）/ `rax0`（5G），导致灯不亮。**这不影响 WiFi 功能**。如需点亮，SSH 登录后执行：

```sh
uci set system.led_wlan2g.dev='ra0'
uci set system.led_wlan5g.dev='rax0'
uci commit system
/etc/init.d/led restart
```

（段名以 `uci show system | grep led` 实际显示为准，或在 LuCI **系统 → LED 配置** 中修改。）

### 5. 定时重启设置

固件集成 ImmortalWrt 官方 `luci-app-autoreboot`，默认计划为**每天 04:00 自动重启**，且已确保 `crond` 开机自启。

- 图形界面：**系统 → 定时重启**（可新增多条计划、按星期/日期/小时/分钟组合，或直接取消勾选 Enable 关闭）；
- 命令行查看计划：`crontab -l | grep autoreboot`；
- 若手动关闭，执行 `/etc/init.d/autoreboot stop` 可立即移除计划。

> 定时重启基于 `crontab`，与 Momo 的定时任务共用 `/etc/crontabs/root`，两者注释标记不同、互不干扰。

---

## 自行编译

1. Fork 本仓库，基于 `openwrt-24.10` 分支修改：
   - `configs/*.config`：勾选/取消软件包；
   - `scripts/diy-part1.sh`：feeds 注入（momo）与失效 feeds 源修复；
   - `scripts/diy-part2.sh`：默认 SSID、opkg 源、Momo 启动修复、定时重启默认计划与 cron 自启；
   - `.github/workflows/*.yml`：feeds 安装阶段克隆 OpenAppFilter 源码。
2. 新建仓库需先开启 Release 写权限：**Settings → Actions → General → Workflow permissions → Read and write permissions**（工作流内也已显式声明 `permissions: contents: write`）。
3. 在 Actions 页面手动触发 `workflow_dispatch`，约 1.5～3 小时后固件自动发布到 Releases。

---

## 来源与致谢

- 源码：[padavanonly/immortalwrt-mt798x-6.6](https://github.com/padavanonly/immortalwrt-mt798x-6.6)
- 编译模板：[P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt) · [中文教程](https://p3terx.com/archives/build-openwrt-with-github-actions.html)
- 插件：[nikkinikki-org/OpenWrt-momo](https://github.com/nikkinikki-org/OpenWrt-momo) · [destan19/OpenAppFilter](https://github.com/destan19/OpenAppFilter)
