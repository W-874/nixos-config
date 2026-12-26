# niri 桌面维护

## 会话与配置

- [NixOS 桌面模块](../modules/desktop.nix) 启用 Dux Greeter、niri、Xwayland、PipeWire、GVfs 和带[定制外观](../pkgs/ses-thunar/README.md)的 Thunar。Dux Shell（DMS）仍提供登录器与默认快捷键，`programs.dux-shell.systemd.enable = false`，不会随用户会话启动 DMS 服务。
- [Home Manager](../home/ses.nix) 启动 `ses.service`。面板、通知、剪贴板、搜索、OSD、媒体、日历与配色由 SES 配置管理。可用 `ses wallpaper set` 修改本机壁纸。避免并行启动争抢托盘或通知总线的第二个 Shell。
- [桌面文件](../home/desktop.nix)默认随系统代际回滚。临时将 `mutableDotfiles` 设为 `true` 并重建，可从 nh 配置的仓库路径实时编辑 `home/niri.kdl` 和 `home/alacritty.toml`。此时回滚系统不会还原这两个文件。Alacritty 的 `ses.toml` 仍在构建时从 SES 导出。
- [系统语言与字体](../modules/i18n.nix)选择 Fcitx5 Wayland 前端和 Rime。[万象配置](../home/rime.nix)提供小鹤双拼和固定快照，用户词库留在本机。XDG 自启负责启动输入法。

## 快捷键

[主配置](../home/niri.kdl) 按顺序加载以下按键。niri 以最后一个匹配的绑定为准。

1. Home Manager 从锁定的 DMS 模板生成 `dms-defaults.kdl`，终端为 Alacritty。
2. 已有的 `~/.config/niri/dms/binds.kdl` 仍会加载，保留本地改动。新机无需创建这个文件。
3. 统一修改末尾的 `binds`。这里的锁屏、启动器和媒体键优先于旧文件里依赖 DMS 服务的按键。

新机直接使用大小为 24 的 Bibata-Modern-Classic 光标。已有的 `dms/cursor.kdl` 可以覆盖此默认值。显示输出、输入和切换器的可选片段也留在本机。换机时核实输出名称与缩放，避免复制会话状态、剪贴板和搜索历史。

| 按键 | 动作 |
| --- | --- |
| Mod+Return、Mod+T | Alacritty |
| Mod+Space、Alt+Space | SES 启动器 |
| Mod+V、Mod+Ctrl+N | 剪贴板、通知 |
| Mod+A、Mod+D、Mod+M、Mod+X | 控制中心、时钟面板、媒体、会话操作 |
| Mod+O、Mod+Q、Mod+方向键或 HJKL | 概览、关闭窗口、移动焦点 |
| Alt+Tab、Alt+反引号 | 按输出、按应用切窗 |
| Mod+Alt+L | 直接运行 Hyprlock |

音量键每次调节 3%，亮度键每次调节 5%。未接入 SES 的 DMS 专属功能（如记事本、窗口规则编辑器）仍依赖 `dms ipc`。仅运行登录器时这些操作不可用。

**先验证锁屏，再依赖快捷键。** SES 的锁屏确认面板与直接调用 Hyprlock 的快捷键走不同路径。系统已配置 Hyprlock PAM。保留备用控制台，分别测试全部显示器的遮挡与解锁。

## 实机检查

在目标图形会话运行。先保留可用的 TTY 和旧系统代际，分别验证冷启动、登录、锁屏、待机唤醒、注销返回登录器及外接屏热插拔。

```bash
niri validate
niri msg -j outputs | jq 'to_entries | map({port:.key, mode:.value.current_mode})'
systemctl --user is-active niri ses pipewire pipewire-pulse wireplumber xdg-desktop-portal
systemctl is-active greetd NetworkManager upower power-profiles-daemon polkit
fcitx5-remote -n
fc-match 'JetBrainsMono Nerd Font'
```

再检查输入法候选框、托盘菜单、通知、剪贴板、截图、Portal 屏幕共享、文件对话框、提权提示和密钥环。蓝牙、背光和电池按实际硬件验证。排障时避免公开通知内容、窗口标题、账户、网络标识和完整会话日志。
