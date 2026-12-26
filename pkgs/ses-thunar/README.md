# Thunar 的 SES 外观

`programs.thunar.package = pkgs.ses-thunar` 保留 NixOS 传入的插件。包装器只为 Thunar 加载 GTK 3 模块，同时改写桌面入口、D-Bus 和用户服务中的启动路径。它使用系统的 adw-gtk3-dark 和 Adwaita 图标，无需运行 SES。

- `thunar.css` 控制配色、控件和框选，`icons/` 只替换符号图标。
- `theme.c` 在构建时编译，加载后阻止模块传给子进程。书签、菜单、视图与缩放仍保存在本机。
- 更换主题后等待文件操作完成，再用 `thunar -q` 退出旧进程并重新打开。用 `type -a thunar` 检查是否有其他安装抢占入口。
- 恢复原版时移除模块中的 `programs.thunar.package` 声明，重新构建、部署并重启 Thunar。

## Attribution

SVGs from Microsoft VS Code Codicons 0.0.45, © Microsoft Corporation.
https://github.com/microsoft/vscode-codicons
CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (see LICENSE-Codicons).
Adapted viewBox padding, fill and symbolic icon names for GTK.
