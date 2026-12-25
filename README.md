# 五台工作站的 NixOS 配置

从仓库根目录的 [flake.nix](flake.nix) 构建。主力机入口是 `nixosConfigurations.home-pc`。这里的 Home Manager 是 NixOS 模块，随系统构建和激活，没有独立的 homeConfigurations。不要将安装器遗留的 /etc/nixos 当作这个 Flake。

| 主机 | nixpkgs / Home Manager | 主机差异 |
|---|---|---|
| home-pc | 26.11 / release-26.11 | 最新内核、NVIDIA 开放模块、外部 systemd-boot 与签名 UKI |
| work-pc | 26.11 / release-26.11 | configuration.nix 内联存储与硬件声明，多个数据挂载 |
| work-vm | 26.11 / release-26.11 | VMware 客户端与 Downloads 共享 |
| thinkpad-x230、thinkpad-x280 | 26.11 / release-26.11 | 各自的硬件、内核和电源配置 |

所有主机共用锁定的 NixOS 26.11 和 Home Manager release-26.11。Home Manager 复用系统包集。硬件选项仍由各主机声明，home-pc 的 linuxPackages_latest 和配套 NVIDIA 驱动也来自 stable，切换前请先构建检查。

[版本例外](overlays/versions.nix) 统一管理显式选源。ChatGPT、Codex 和三个 Antigravity 包跟随锁定的 nixpkgs-master。niri 使用上游 main 的 flake，提交由 flake.lock 固定，构建依赖跟随 nixpkgs-unstable。用 `nix flake update niri` 单独更新。新增普通软件直接使用 pkgs，需要例外时只将包名加入一个列表。独立打包的软件仍按各自的版本和哈希构建。根目录按需包使用相同的版本策略，各项目模板保留独立锁文件。

在一台机器上按需执行 `nix flake update nixpkgs home-manager`、`nix flake update nixpkgs-master` 或 `nix flake update nixpkgs-unstable`，检查并提交 flake.lock。其他机器检出同一提交后重建，无需分别更新锁文件。

## 从 Git 恢复

1. 在可信的 x86_64-linux 环境准备 Git、Nix、nix-command 和 flakes。先确认远端、分支与签名者，从可信来源验证提交。使用已获授权的远端地址，下面使用 Bash。
2. 默认检出位置是 /home/walker874/nixos-config。目录已存在时先看 git status 和 git remote -v，避免覆盖本地修改。仓库可从其他位置求值，但 nh 和可选的实时编辑模式依赖默认位置。
3. 核对 hosts 下目标的 UUID、子卷、ESP、引导模式、显卡、用户名和 stateVersion。只在匹配的主机上部署。系统用户的初始登录方式需另行准备。
4. 先完成下面的无激活验证。首次登录检查 Home Manager 的 .backup 冲突、输入法部署、桌面服务和登录代理。不要用源码覆盖整个家目录。

```bash
# 将 REMOTE 设为已经确认的 Git 地址，在目标目录不存在时运行
git clone --branch feat/home-pc "$REMOTE" ~/nixos-config
cd ~/nixos-config
git status -sb
git log -1 --show-signature
git fsck --full
```

## 配置地图

- hosts/*/configuration.nix 由目录名自动发现。除 work-pc 外，各自主机导入独立 hardware-configuration.nix。
- modules/workstation.nix 汇集共享模块。core、account、store 管理网络、语言、用户、nh、存储优化和回收。account 导入 home/default.nix，使用全局包集与用户 profile，冲突备份后缀为 backup。
- desktop、dms、input-method、fonts 管理 niri、登录器、音视频、认证、Fcitx5 和字体。[桌面功能基线](docs/desktop-baseline.md)列出哪些行为由 DMS 和本地状态提供。
- tools、applications、game-development、compatibility 提供工具、QQ、1Password、Godot、Podman、Flatpak 和兼容层。Sparkle 使用受限的 Mihomo 包装器。cc-switch 是覆盖包定义的 overlay。pkgs/helium.nix 封装上游浏览器。kvm.nix 按主机选择导入。
- home 管理 fish、Alacritty、Fuzzel、niri、Rime、开发工具、应用和媒体软件。静态 KDL、TOML、YAML 在相邻目录。mutableDotfiles 默认关闭，打开后 niri 和 Alacritty 主文件改为仓库外链。
- modules/secure-boot 是 home-pc 专用引导钩子和验证脚本。[引导维护](modules/secure-boot/README.md)、[YubiKey](docs/yubikey.md)、[开发环境](docs/development.md)分别说明恢复边界。templates 下每个目录都是独立项目模板。
- .github/workflows/check-hosts.yml 在 PR、master 推送或手动触发时检查锁定的 Flake 并求值各主机。不替代实际构建。

## 必须在机器上另行准备

| 依赖 | 恢复方式 |
|---|---|
| home-pc 的引导链 | 保留已受信的外部 systemd-boot。核对 /efi 的 ESP 和 /boot 的 XBOOTLDR。签名钩子在部署时需要 /var/lib/sbctl/keys/db/db.key 与 db.pem，按原机受控离线备份恢复，父目录和文件仅 root 可访问。证书必须与主机声明相符。构建无需私钥。不得把密钥读进 Nix Store。 |
| 启动偏好 | 本机 EFI 默认模式为 nixos-home-pc-*.efi，菜单 3 秒。这是固件变量，不随 Git 同步。换机先核实真实入口，不复制固件变量。 |
| 用户与网络 | 从可信备份单独恢复 ~/.ssh、~/.gnupg 或使用现有硬件令牌。Git 身份、签名、应用登录、代理订阅、密码库均由用户维护。NetworkManager 的 /etc/NetworkManager/system-connections 由系统或管理员重新配置。 |
| 桌面偏好 | ~/.config/dms 与 ~/.local/state/dms 由应用管理。首次启动由锁定包提供默认值。依据基线在 UI 逐项复核，按显示器重新配置输出，按需选择壁纸。不得复制会话、剪贴板或搜索历史。Home Manager 在重建时从 SES 配置生成 Alacritty 的 ses.toml。 |
| 下载与硬件 | 需要可访问的 Nix 缓存或上游固定哈希资源，包括 MiSans、万象语法模型、Helium、QQ 与 CC Switch。锁定哈希不能保证第三方永久提供下载。VM 共享和 work-pc 数据卷需另行提供。 |

.gitignore 是误操作防线。提交前仍须审查 git diff --cached 和新文件，尤其是已跟踪文件、私有 URL、Wi-Fi、认证材料和硬件标识。不要将秘密放入 Flake 源树或通过路径插值引用。

## 无激活验证

```bash
git diff --check
git diff --cached --check
nix flake check --no-update-lock-file
nix build --no-link --no-update-lock-file --print-out-paths .#nixosConfigurations.home-pc.config.system.build.toplevel
nix build --no-link --no-update-lock-file --print-out-paths .#nixosConfigurations.home-pc.config.home-manager.users.walker874.home.activationPackage
readlink -f /run/current-system /run/booted-system /nix/var/nix/profiles/system
systemctl is-active home-manager-walker874.service
```

可将提交克隆到临时空目录并重复上述检查。比较输出路径与 /run/current-system 和 Home Manager 服务的 ExecStart。相同输出证明声明式闭包一致，无法证明所有应用状态一致。--no-link 不保留 GC 引用，延迟部署时从锁定源码重新构建。

## 新增主机、更新与回滚

新建 hosts/主机名/configuration.nix，导入在该设备采集并审核的硬件声明，设置引导、存储与初始 stateVersion。共享模块和主机名由根 Flake 注入。新主机继承统一的 stable 基线。将新增文件加入 Git 后求值，先构建再考虑部署。不要复制其他机器的分区标识或 UKI 密钥。

平时保留锁文件。明确安排升级时，用 nix flake update 输入名 只更新选定输入及其必要依赖，检查锁差异、五机求值和目标构建。不要连带修改 stateVersion。fish 的 nru 缩写会请求更新，日常复现不要使用它。

实际部署是单独的管理员操作。完成备份和引导前置检查后在仓库运行 `sudo nixos-rebuild switch --flake .#home-pc`。回退前用 `sudo nixos-rebuild list-generations` 确认上一代，必要时从启动菜单手选旧 UKI，再用 `sudo nixos-rebuild switch --rollback`。源码可通过 git revert 单独回退。用户数据和应用数据库不随系统代际自动回滚。既有每周 30 天 GC 策略与 UKI 独立保留机制详见对应模块。

## Sparkle 与 TUN

五台主机共用 [Sparkle 模块](modules/sparkle.nix)。首次切换后注销并重新登录，运行 `id -nG` 确认有 `sparkle-tun` 组。退出旧 Verge 及其代理后，从应用菜单启动 Sparkle，手动导入可信订阅并选择节点。新建配置默认开启 TUN 和自动路由。已有 Sparkle 配置保留原值，必要时在界面开启 TUN。没有启用额外的常驻代理或自动迁移订阅。

使用默认 Mihomo 内核和直接运行模式，无需安装服务或手动提权。仅组内用户能执行 `/run/wrappers/bin/sparkle-mihomo`。启动后用 `ip link show mihomo` 和 `ip rule` 检查接口与路由。如网络异常，先在 Sparkle 关闭 TUN，检查订阅、DNS 与其他 VPN。更新 Sparkle 时请验证补丁能应用并重新测试。旧 Verge 个人配置未删除。
