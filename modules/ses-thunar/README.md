# SES Thunar

共享的 modules/desktop.nix 通过 programs.thunar.package 引用这里。保留原来的
plugins 和 adw-gtk3 系统包。其他 NixOS 配置也可复制本目录并在启用 Thunar
的模块中设置 `programs.thunar.package = import ./ses-thunar { inherit pkgs; };`
并安装 pkgs.adw-gtk3。适用于支持 thunarPlugins 的 GTK3 版 Thunar。

在配置仓库根目录用 nh os build 验证，再运行 nh os switch。文件传输结束后
用 thunar -q 退出旧进程，再打开 thunar。若仍使用旧外观，检查
type -a thunar 是否指向其他独立安装的版本，以及是否存在提前启动的旧服务。
不要同时启动预览脚本。使用独立安装的 Thunar 会绕过本模块。

- thunar.css 管理 SES 颜色、控件和框选。个别版本的文件高亮仍有圆角。
- icons 只覆盖符号图标，彩色图标继承 Adwaita。
- theme.c 在 Nix 构建期编译。包装器仅为 Thunar 加载模块。未替换用户配置目录，
  书签、设备、视图状态、菜单显隐与缩放仍由各机 Thunar 保存。
- 不依赖 SES 服务。没有动态调色板同步。移除 desktop.nix 中的 package 行
  并重新构建、重启 Thunar 即可停用。

## Attribution

SVGs from Microsoft VS Code Codicons 0.0.45, © Microsoft Corporation.
https://github.com/microsoft/vscode-codicons
CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (see LICENSE-Codicons).
Adapted viewBox padding, fill and symbolic icon names for GTK.
