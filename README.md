# 一份个人环境，多台 NixOS 设备

`walker874` 的所有主机共享同一套应用、开发工具、Fish 和 niri 桌面，虚拟机也一样。根 [Flake](flake.nix) 从 `hosts/*/configuration.nix` 自动发现机器，目录名就是主机名。Home Manager 作为 NixOS 模块随系统构建和激活，复用同一个只读包集。

| 主机 | 独立配置 |
| --- | --- |
| [home-pc](hosts/home-pc) | 外部 systemd-boot、签名 UKI、最新内核、NVIDIA 开放驱动 |
| [work-pc](hosts/work-pc) | systemd-boot、独立 XBOOTLDR、NVIDIA、数据卷、NTFS 和团队 NAS |
| [work-vm](hosts/work-vm) | VMware 客户端、Downloads 共享、最新内核 |
| [thinkpad-x230](hosts/thinkpad-x230) | ext4、磁盘交换与恢复设备、最新内核、LocalSend 入站规则 |
| [thinkpad-x280](hosts/thinkpad-x280) | Btrfs、Intel 媒体驱动、温控 |
| [thinkpad-x61](hosts/thinkpad-x61) | CrabEFI、systemd-boot、最新内核、LZ4 ZRAM、本机编译并发限制 |

计算机互联、设备审批、YubiKey 授权、代理共存和远程部署见 [Tailscale 与 OpenSSH 操作手册](docs/tailnet-plan.md)。

## 经常修改的地方

| 要做的事 | 入口 |
| --- | --- |
| 给所有机器装一个应用 | 在 [home/applications.nix](home/applications.nix) 的 `home.packages` 加一个包名。通用开发工具放在 [home/development.nix](home/development.nix) |
| 改 Fish、缩写或用户配置 | [home/default.nix](home/default.nix) 及其显式导入的模块 |
| 改快捷键或桌面 | 在 [home/niri.kdl](home/niri.kdl) 末尾的 `binds` 中修改按键。终端见 [alacritty.toml](home/alacritty.toml)，面板和主题见 [ses.nix](home/ses.nix)。参阅[桌面维护](docs/desktop.md) |
| 配置系统服务和软件 | [modules/default.nix](modules/default.nix) 管账户和 Nix。[tools](modules/tools.nix) 管系统工具，[applications](modules/applications.nix) 管 Steam、QQ、1Password 和兼容层，[desktop](modules/desktop.nix) 管登录和桌面服务 |
| 改输入法、字体或安全策略 | [i18n](modules/i18n.nix)、[Rime](home/rime.nix)、[security](modules/security.nix)、[Sparkle](modules/sparkle.nix) |
| 换软件来源 | 默认用锁定的 `nixos-26.11`。普通顶层包在 [versions.nix](overlays/versions.nix) 的 `exceptions` 中指定，例如 `inkscape = "unstable";`。也可选 `"master"`，删除该项恢复 stable |
| 自定义打包 | 在 [pkgs/](pkgs) 写包和固定哈希，在 [pkgs/default.nix](pkgs/default.nix) 注册 `callPackage` 或补丁，再从对应的共享模块引用 |
| 进入项目环境 | `nix develop .#rust`，或在空目录运行 `nix flake init -t ~/nixos-config#rust`。按需使用 `nix run .#blender`，详见[模板与工具](docs/development.md) |

普通安装直接引用 `pkgs`。Home Manager 跟随 release-26.11。ChatGPT、Codex 和三个 Antigravity 包从 master 取。niri 在版本策略中单独引用上游 main 的锁定提交。定制包在 [pkgs/default.nix](pkgs/default.nix) 注册，版本与哈希在各自的包文件中维护。

按需更新指定输入，例如 `nix flake update nixpkgs home-manager`、`nix flake update nixpkgs-master` 或 `nix flake update niri`。`nix flake update nixpkgs-unstable` 也会改变 niri 的构建依赖。审核锁文件、验证后提交，其他机器检出同一提交。模板有独立锁。升级时保留现有的系统与 Home Manager `stateVersion`。

## 增删主机

1. 在新机上核对实际硬件，创建 `hosts/<主机名>/configuration.nix` 和 `hardware-configuration.nix`。前者导入后者，声明启动方式、必要的设备差异和安装时的 `system.stateVersion`。
2. 审核 UUID、分区、交换、驱动及网络。当前平台统一为 `x86_64-linux`，移除生成文件里重复的 `nixpkgs.hostPlatform`。不要复制别机的引导项、凭据或分区标识。只在需要的主机导入硬件模块，例如 [NVIDIA](modules/hardware/nvidia.nix)。
3. 把两个文件加入 Git，运行下方检查。无需选择软件、导入 Home Manager 或修改 Flake。停用设备时移除对应主机目录并重新检查。

若某台设备有已确认的驱动问题，只在该主机的 `configuration.nix` 加入针对该应用的参数。例如 Chrome 需要关闭硬件加速时，可设置下方策略，重启浏览器后用 `chrome://policy` 和 `chrome://gpu` 核实。驱动修复后移除。

```nix
environment.etc."opt/chrome/policies/managed/hardware.json".text = builtins.toJSON {
  HardwareAccelerationModeEnabled = false;
};
```

## 验证、部署与回滚

在仓库根目录运行。以下以 Bash 和 `home-pc` 为例，先替换为目标主机。

```bash
host=home-pc
git diff --check
git diff --cached --check
nix flake check --no-update-lock-file
nix build --no-link --no-update-lock-file --print-out-paths ".#nixosConfigurations.$host.config.system.build.toplevel"
```

[检查](checks.nix)会求值所有系统、比较用户环境和软件声明、运行 Nix 格式及静态检查。[CI](.github/workflows/check-hosts.yml) 还会用各自的锁求值模板。快速求值可加 `--no-build`，格式化用 `nix fmt -- 文件.nix`。完整系统构建与实机启动需分别验证。

部署前阅读[恢复与本机准备](docs/recovery.md)，特别是 [home-pc 签名引导](modules/secure-boot/README.md)。在已核对的目标机器上，管理员可用 `sudo nixos-rebuild switch --flake ".#$host"` 部署。默认检出位置是 `~/nixos-config`，Fish 的 `nrb` 和 `nrs` 分别构建、切换，`nru` 会更新依赖并切换系统。

回滚前用 `sudo nixos-rebuild list-generations` 核对代际，必要时从启动菜单选择旧代，再用 `sudo nixos-rebuild switch --rollback`。外部 UKI 下次启动仍要确认选中代。源码用 `git revert` 回退，用户文件与应用数据库需另行恢复。
