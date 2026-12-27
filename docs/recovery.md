# 恢复与本机准备

## 从 Git 恢复

在可信的 x86_64-linux 环境准备 Git、Nix、`nix-command` 和 `flakes`。确认远端、分支和提交来源。已有检出先检查本地改动及远端，避免覆盖。只在目标目录不存在时克隆。

```bash
git clone https://github.com/W-874/nixos-config.git ~/nixos-config
cd ~/nixos-config
git status -sb
git log -1 --show-signature
git fsck --full
```

默认主机配置来自此仓库。使用其他路径时一并调整 [nh 的 flake 路径](../modules/default.nix)。先准备本地登录方式和备用控制台，再按 [README](../README.md) 验证并构建。构建成功只证明产物可生成，`--no-link` 不会保留额外的 GC 引用。

## 主机检查

- **home-pc** 由 Fedora 维护受信 systemd-boot。确认 ESP 在 `/efi`，XBOOTLDR 在 `/boot`。按[签名和恢复流程](../modules/secure-boot/README.md)从受控离线备份恢复 db 密钥与证书，核对指纹和访问权限。构建无需私钥，部署时才签名。不要把密钥或固件变量复制给其他机器。
- **work-pc** 检查 WPCROOT、WPCBOOT、WPCDATA、ESP 和 Windows 数据盘。团队共享按需挂到 `/mnt/team`，需单独提供 root 独占的 `/etc/team-nas.credentials`。确认本地 UID/GID 与挂载选项匹配。CIFS 工具由文件系统模块提供。
- **work-vm** 在宿主机开放 Downloads 共享，检查来宾的用户和组编号。不要把共享目录当成本地备份。需要 YubiKey 时把 USB 设备连接到来宾系统。
- **X61** 使用 CrabEFI 和 systemd-boot。首次安装前确认内置 SSD 的 EFI 分区 `5992-4D2D` 已挂载到 `/efi`。使用 `sudo nixos-rebuild boot --install-bootloader --flake .#thinkpad-x61` 安装引导器，检查 `/efi/EFI/BOOT/BOOTX64.EFI` 及默认启动项。保留救援 U 盘，直到确认可以从内置盘独立启动。
- **X230** 的休眠目标与磁盘交换共用[同一个 UUID](../hosts/thinkpad-x230/hardware-configuration.nix)。只有 X230 为 LocalSend 打开 TCP/UDP 53317。

## 账户与服务

- 登录凭据、Git 身份、签名、密码库、代理订阅、应用登录和 NetworkManager 连接由本机或受控备份提供。按需恢复 `~/.ssh`、`~/.gnupg` 或使用[原有 YubiKey](yubikey.md)。
- 所有主机通过[安全模块](../modules/security.nix)启用 SSH 服务端，并在防火墙放行 TCP 22。普通用户暂时可以使用本机密码登录，禁止 root 远程登录。保留当前会话，逐台验证新会话可以用公钥登录，再将 `PasswordAuthentication` 改为 `false` 并在各台机器重新部署。不要直接删除该项，当前 NixOS 默认允许密码登录。
- 在仓库和 Nix Store 外保存秘密。不要在 Nix 表达式中读取凭据内容。提交前检查新增文件及 `git diff --cached`，尤其注意私有地址、认证材料与网络配置。`.gitignore` 无法保护已跟踪文件。
- Home Manager 由系统激活，冲突备份后缀为 `.backup`。检查会拒绝强制覆盖现有文件的声明。部署前核对同名备份，尤其是 `~/.config/fontconfig/conf.d/` 下的本地修改。首次登录核对[桌面会话](desktop.md)、输入法及 SSH 代理。
- 预先确认可获取锁定资源，包括 MiSans、万象语法模型、Helium、QQ 和 CC Switch。哈希只能校验内容，无法保证上游持续提供下载。

```bash
readlink -f /run/current-system /run/booted-system /nix/var/nix/profiles/system
systemctl is-active home-manager-walker874.service
```

系统每周执行一次超过 30 天的代际清理。外部 UKI 使用独立的闭包引用，不能手工清掉。回滚系统不会回滚可写状态。

## Sparkle 与 TUN

[系统模块](../modules/sparkle.nix)把网络能力限制在 `sparkle-tun` 组可执行的 `/run/wrappers/bin/sparkle-mihomo`。首次部署后重新登录，用 `id -nG` 确认组成员身份。退出其他代理，再从菜单启动 Sparkle，手动导入可信订阅并选择节点。

使用默认 Mihomo 和直接运行模式，无需另装服务或手动提权。新配置默认启用 TUN 和自动路由，已有配置沿用原值。用 `ip link show mihomo` 和 `ip rule` 检查接口与路由。异常时先关闭 TUN，检查订阅、DNS 和其他 VPN。更新 Sparkle 后复测[权限补丁](../pkgs/sparkle-nixos.patch)与路由。
