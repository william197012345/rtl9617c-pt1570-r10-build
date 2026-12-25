# RTL9617C 云编译仓库（友华 PT1570-R10 / 4GE）

在 GitHub Actions 里按需编译 **crysister/rtl9617c-immortalwrt（ImmortalWrt，Linux 6.18，target `taurus` / 子目标 `generic`）** 固件，固定机型 `youhua_pt1570_r10_4ge`，插件在跑之前自己勾。

> **固件默认网络与账号**：首启默认 `LAN1 = WAN`（DHCP 客户端）、`LAN2 / LAN3 / LAN4 = LAN`（桥接在 `br-lan`），
> LAN 地址 `192.168.2.1/24`，LuCI / SSH 用户名 `root`，密码 `root`。
> 默认时区 `Asia/Shanghai`，LuCI 中文界面 + Argon 主题，2.4G / 5G WiFi 默认地区 `US`。
> 由 `files/etc/uci-defaults/99-zz-pt1570-defaults` 在首次启动时写入，后续可自行在 LuCI 修改。

> ⚠️ **机型限制**：PT1570-R10（4GE）与 PT1570-H10-CU / H10-CT（2.5G）硬件不同，固件**不能互刷**。本仓库只编 PT1570-R10（4GE）。

---

## 一、这里有什么

```
.
├── .github/workflows/build.yml          # 工作流本体（手动触发 / 可选定时）
├── configs/
│   ├── base.config                      # 基础项（squashfs、ccache、uhttpd、中文、Argon、内核模块、RTL9617C 原生 LuCI）
│   └── plugins/
│       ├── passwall-core.config         # PassWall 标准档：仅 Sing-Box 内核 / SmartDNS（不含 Xray、haproxy）
│       ├── passwall-full.config         # PassWall 全档增量：Hysteria2 / ShadowTLS
│       ├── openclash.config             # OpenClash + 内置 Clash.Meta 核心
│       ├── istore.config                # iStore 软件中心
│       ├── adguardhome.config           # AdGuard Home
│       ├── zerotier.config              # ZeroTier
│       ├── upnp-wol-ddns.config         # UPnP / 网络唤醒 / DDNS(Cloudflare)
│       ├── diskman.config               # DiskMan 磁盘管理 + USB 存储文件系统
│       └── diag-tools.config            # ttyd 网页终端 + iperf3 / tcpdump / htop / nano
├── files/
│   ├── etc/uci-defaults/99-zz-pt1570-defaults   # 默认 LAN/WAN、账号、时区、中文+Argon、WiFi US
│   └── etc/board.d/99-zz-pt1570-ports           # board.json 端口角色与 UCI 一致，概览不显示未使用的 pon0
├── packages/
│   └── openclash-core-meta/
│       └── Makefile                     # 预编译 Clash.Meta(mihomo) aarch64 核心小包定义
└── scripts/
    ├── gen-config.sh                    # 固定机型 + 勾选 → .config 种子 + 期望包清单
    └── verify-config.sh                 # defconfig 后逐项断言，被裁掉就停
```

与 `zwrt-zx279133v1-build` 的关系：交互和默认插件组合保持一致，但**平台不同**——PT1570-R10 是 Realtek RTL9617C（`taurus/generic`），不是 ZX279133，所以上游源码换成 `crysister/rtl9617c-immortalwrt`，并额外内置 RTL9617C 原生 LuCI 组件（PON / PE / QoS v2 / IPTV v2 / 温度挂件）。

### 工作流做了什么

1. 安装编译依赖（含 clang/LLVM、Rust `aarch64-unknown-linux-musl`，供 `rtl9617c-pon-control` 与 WFO 固件编译）。
2. 拉取 `crysister/rtl9617c-immortalwrt`（默认 `master`，可填分支或提交）。
3. 注入默认 overlay、OpenClash 核心包、iStore 源（按勾选）。
4. 更新 feeds，并把 `rtl9617c-packages` / `rtl9617c-toys` 锁到已验证的提交：
   - `rtl9617c-packages@d7e2e87ca045ed151cb3f52872cd547094916e67`
   - `rtl9617c-toys@c99f6fc2483d2eeb0ddbe014b9391a733682df81`
5. 递归拉取 `feeds/rtl9617c` 的 git submodule（PON / PE / QoS / IPTV / 状态挂件）。
6. 生成 `.config` 种子 → `make defconfig` → `verify-config.sh` 逐项核对。
7. 下载源码包 → 编译 → 核对 manifest → 上传 artifact / 发布 Release。

> 不 fork 上游源码：仓库里只有配置和工作流，上游更新只需重新跑一次。
> 不允许「静默缺插件」：`make defconfig` 会按依赖把包悄悄改成 `n`，`verify-config.sh` 会直接让构建失败。

---

## 二、一次跑起来

仓库 → **Actions** → 左侧 **Build RTL9617C Firmware (PT1570-R10)** → **Run workflow** → 勾选插件 → 运行。

首次约 60~120 分钟（全量工具链 + ccache 冷启动 + Rust/clang 组件），之后命中缓存会快不少。

> 发布 Release 需要在仓库 **Settings → Actions → General → Workflow permissions** 选择
> **Read and write permissions**（或不发布，把 `publish_release` 关掉只留 artifact）。

| 输入 | 默认 | 说明 |
|---|---|---|
| `passwall` | `standard` | `none` / `standard`（仅 Sing-Box 内核 + SmartDNS，不打包 Xray）/ `full`（再加 Hysteria2、ShadowTLS）；haproxy 默认关闭 |
| `openclash` | `true` | 集成 OpenClash，内置 Clash.Meta (mihomo) aarch64 核心，开机不用联网下载核心 |
| `istore` | `false` | iStore 软件中心（自动注入 linkease/istore 源） |
| `adguardhome` | `false` | AdGuard Home，要和 dnsmasq 让出 53 端口 |
| `zerotier` | `false` | ZeroTier 异地组网 |
| `upnp_wol_ddns` | `true` | UPnP 映射 + 网络唤醒 + DDNS(Cloudflare) |
| `diskman` | `true` | DiskMan（USB 硬盘分区 / 格式化 / SMART） |
| `diag_tools` | `true` | ttyd 网页终端 + iperf3 / tcpdump / htop / curl / nano |
| `initramfs` | `true` | 同时产出 `initramfs-recovery.itb`（首刷 TFTP 引导、救砖） |
| `extra_packages` | 空 | 自由追加，空格分隔，如 `luci-app-mosdns kmod-usb-net-rndis`；前缀 `!` 表示强制排除 |
| `source_ref` | `master` | 上游分支或提交；想钉死版本就填 commit 短哈希 |
| `publish_release` | `true` | 关掉就只在 Actions 里留 artifact |

### 默认内置（无需勾选）

- **Web 与界面**：`luci`、`luci-mod-system`、`luci-mod-network`、`luci-mod-status`、`luci-app-firewall`、`luci-compat`、显式 `uhttpd` + `uhttpd-mod-ubus`、`luci-theme-argon`、`CONFIG_LUCI_LANG_zh_Hans=y`
- **DNS / 代理依赖**：`dnsmasq-full`（明确关闭普通 `dnsmasq`）、`kmod-nf-flow`、`kmod-nft-bridge`、`kmod-nft-offload`、`kmod-nft-tproxy`、`kmod-tun`、`kmod-inet-diag`、`kmod-sched-cake`、`kmod-tcp-bbr`、`kmod-wireguard`
- **RTL9617C 原生组件**：`luci-app-rtl9617c-pon`、`luci-app-rtl9617c-pe`、`luci-app-rtl9617c-qos-v2`、`luci-app-rtl9617c-iptv-v2`、`luci-app-rtl9617c-status-temp`；设备侧 `rtl9617c-pon-control`、`rtl9617c-pe-offload`、`omcproxy` 与 WiFi 驱动由上游 `DEVICE_PACKAGES` 自动带入
- **默认网络**：`lan1=WAN`、`lan2~lan4=LAN`、`192.168.2.1/24`、`root/root`、`Asia/Shanghai`、中文、Argon、WiFi 2.4G/5G 国家 `US`；`board.json` 不把 `pon0` 放进端口概览

> 说明：与 ZX279133 仓库相比，`passwall=full` 只增加 Hysteria2 + ShadowTLS —— ImmortalWrt 的 `luci-app-passwall` 没有 Brook 选项，写了也会被 defconfig 裁掉。

---

## 三、产物与刷机

Release（或 Actions artifact）里会有：

| 文件 | 用途 |
|---|---|
| `immortalwrt-taurus-generic-youhua_pt1570_r10_4ge-squashfs-sysupgrade.itb` | 正式固件，`sysupgrade` 用 |
| `immortalwrt-taurus-generic-youhua_pt1570_r10_4ge-initramfs-recovery.itb` | 内存版，TFTP 引导 / 救砖 |
| `sha256sums` | 校验，刷之前先对一遍 |
| `*.manifest` | 固件里到底装了哪些包（核对插件是否真的进去了） |
| `config.buildinfo` / `feeds.buildinfo` / `profiles.json` | 本次完整配置，便于复现 |

刷机提示：

- 只适用于 **PT1570-R10（4GE）**，不要刷 PT1570-H10-CU / H10-CT（2.5G）。
- 首次刷入 / 救砖：用 `initramfs-recovery.itb` 走 U-Boot TFTP 引导，确认网口、WiFi、PON 状态正常后再在内存版系统里 `sysupgrade` 写正式固件。
- 已经是 ImmortalWrt 的机器：直接刷 `sysupgrade.itb`，需要保留配置就不要加 `-n`。
- 刷完默认管理地址 `http://192.168.2.1`，账号 `root / root`；默认 `LAN1` 接上游光猫/路由做 WAN，`LAN2~LAN4` 接终端。

---

## 四、出问题先看这几条

| 症状 | 原因 / 处理 |
|---|---|
| `verify-config.sh` 报某包被裁掉 | 包名不在当前 feeds，或依赖不满足。重点检查 `feeds/rtl9617c` 子模块是否拉齐（`git -C feeds/rtl9617c submodule update --init --recursive`） |
| `feeds update` 或子模块克隆失败 | 多为网络抖动，重跑一次；feeds 已锁定到提交，不会漂移 |
| `rtl9617c-pon-control` 编译报缺 cargo / target | 检查工作流「安装编译依赖与 Rust 工具链」步骤是否成功执行 `rustup target add aarch64-unknown-linux-musl` |
| `luci` 打不开 / 只有 luci-base | 确认 `uhttpd`、`uhttpd-mod-ubus`、`luci-theme-argon` 在 manifest 里；本仓库已在 `base.config` 显式选上 |
| 5G 开不了 160MHz | 默认 WiFi 国家已设 `US`；如果手动改过国家，LuCI 里把 2.4G/5G 都设为 `US` 再重启无线 |
| 概览出现 `pon0` 未连接 | 确认 `files/etc/board.d/99-zz-pt1570-ports` 已注入并在首启执行；已刷机后可清 `/etc/board.json` 重启，或直接 `uci set` 后重启 |
| `make download` 失败 | 上游源偶尔 403/超时，工作流带 3 次重试；持续失败重跑，`dl/` 缓存会跳过已下好的 |
| Release 403 / 不发布 | Settings → Actions → General → Workflow permissions 改成 Read and write |
| 编译超时 | 同时勾 OpenClash + 全档 PassWall 会增加耗时；先跑默认组合攒 ccache |

---

## 五、改配置

- **只加几个包**：不改代码，跑的时候在 `extra_packages` 里写包名即可。
- **固化组合**：在 `configs/plugins/` 加片段，在 `scripts/gen-config.sh` 里加 `frag xxx.config`，再在 `build.yml` 加一个 `type: boolean` 输入。
- **更新 RTL9617C feeds**：把 `build.yml` 中 `rtl9617c` / `rtl9617c_toys` 的 `^<sha>` 换成上游新提交（先看上游 `feeds.conf.default` 与子模块状态）。
- **更新 Clash.Meta 核心**：在 `vernesong/OpenClash` 的 `core` 分支 `master/meta/checksums.txt` 找 `clash-linux-arm64.tar.gz` 的新 hash，同时改 `packages/openclash-core-meta/Makefile` 的 `PKG_VERSION` 和 `PKG_HASH`。

---

## 六、本地复现同一份固件

```bash
git init openwrt
git -C openwrt remote add origin https://github.com/crysister/rtl9617c-immortalwrt.git
git -C openwrt fetch --depth=1 origin master
git -C openwrt checkout FETCH_HEAD
cd openwrt

# 按本仓库的方式锁定 feeds，再更新并拉子模块
sed -i -E 's#^(src-git rtl9617c https://github.com/crysister/rtl9617c-packages\.git).*#\1^d7e2e87ca045ed151cb3f52872cd547094916e67#' feeds.conf.default
sed -i -E 's#^(src-git rtl9617c_toys https://github.com/crysister/rtl9617c-toys\.git).*#\1^c99f6fc2483d2eeb0ddbe014b9391a733682df81#' feeds.conf.default
./scripts/feeds update -a
(cd feeds/rtl9617c && git submodule update --init --recursive)
./scripts/feeds install -a
./scripts/feeds install -a -f -p rtl9617c
./scripts/feeds install -a -f -p rtl9617c_toys

# 回到本仓库，按同样输入生成种子
INPUT_PASSWALL=standard INPUT_OPENCLASH=true INPUT_DISKMAN=true \
INPUT_UPNP_WOL_DDNS=true INPUT_DIAG_TOOLS=true INPUT_INITRAMFS=true \
bash scripts/gen-config.sh build/seed.config
cp build/seed.config ../openwrt/.config
cd ../openwrt && make defconfig
bash ../scripts/verify-config.sh ../build/seed.config .config
make -j$(nproc) download && make -j$(nproc)
```

产物在 `openwrt/bin/targets/taurus/generic/`。
