# 工作站开发环境

所有设备使用相同的系统包集和 Home Manager 配置。根开发环境取根锁中的 stable，按需程序与工作站使用同一份版本策略。模板面向启用了 flakes 和 nix-command 的 x86_64-linux，生成后不依赖本仓库。以下示例使用 fish。

## 临时使用

```fish
set repo ~/nixos-config
nix develop "$repo#rust"
# 完成后用 exit 退出
nix run "$repo#firefox"
```

可按需运行 firefox、blender、unityhub、kicad、ghidra、obs-studio、android-studio、ollama、ollama-cuda、godot_4_8 和 podman-compose。若软件有多个入口，用 `nix shell "$repo#包名"` 后选择命令。Unity 编辑器和模型另行下载，仓库不代办登录、不启动推理服务。需要 Android Studio 继承 SDK 时，在 android 或 flutter 环境中启动。

如要在实体机上托管虚拟机，先核实硬件虚拟化和授权范围。当前没有主机启用 libvirtd。需要时由对应主机启用 `virtualisation.libvirtd` 并单独审核 `libvirtd` 组成员，重新登录后确认权限。图形客户端可在共享应用中添加 `virt-manager`。停用服务不会自动移除虚拟磁盘。

## 创建独立项目

只在新的空目录操作。已有项目先在旁边生成模板并审查差异，尤其是已有锁文件和忽略规则。

```fish
set repo ~/nixos-config
mkdir demo-rust
cd demo-rust
nix flake init -t "$repo#rust"
nvim flake.nix flake.lock .envrc .gitignore
git init
git add flake.nix flake.lock .envrc .gitignore
nix develop
# 退出后，仅在确认信任本项目及其输入时启用自动加载
direnv allow .
```

将这四个文件纳入项目版本控制。其他设备检出后可直接 nix develop，不需要 direnv。工作站 fish 已集成 direnv 和 nix-direnv。外部项目的 .envrc、flake、shellHook 以及后续变更都可能执行命令，逐次审查，禁止全局白名单。direnv 对 .envrc 的授权不代表它会要求重新批准每次 flake 变动。

| 模板 | 范围 |
|---|---|
| android | JDK 17、Gradle、SDK 36、Build Tools 36.0.0 |
| flutter | 同上，另含 Flutter 自带的 Dart、Clang、GTK 3、CMake 和 Ninja |
| cpp | 默认编译器、Meson、CMake、Ninja、clang-tools、GDB、LLDB、NASM |
| rust | rustc、Cargo、rustfmt、Clippy、rust-analyzer、OpenSSL |
| go | Go、gopls、Delve |
| python | Python、uv、Ruff、pkg-config |
| node | Node、pnpm、TypeScript 和语言服务 |
| godot / godot48 | Godot 默认稳定版或 4.8，均带 Git LFS |
| hardware | Arm GCC、OpenOCD、flashrom、串口、sigrok、PulseView、dtc |
| analysis | Ghidra、JADX、Apktool、binutils、GDB |
| cuda | 匹配的主机编译器、NVCC、cudart、cuBLAS、Python、uv |
| media | FFmpeg、ImageMagick、SoX、MediaInfo、ExifTool |
| dotnet | .NET SDK 10，旧项目按 global.json 调整 SDK 和 DOTNET_ROOT |

Android 和 Flutter 模板按本机用户已接受的 SDK 许可启用 withSdk。分享前告知接收者，未接受者应在求值前设为 false，改用 android-tools。默认不含模拟器和 NDK。项目使用受信任的 Gradle Wrapper 固定构建版本，SDK 在只读 Store，按项目修改模板的 API、构建工具及 AAPT2 路径。CUDA 依赖主机驱动，硬件访问依赖主机 udev 与权限。Godot 升级先在项目副本中测试导入、插件和同版本导出模板，保留原版项目。

## 更新与清理

在项目内运行 `nix flake update nixpkgs`，检查 git diff、进入开发环境并执行项目测试后再提交。单独维护 uv.lock、Cargo.lock、pnpm-lock.yaml 等。回退时从已验证的提交恢复项目 flake 和锁文件，保留本地未提交改动。根仓库与各模板锁独立，更新根输入不会改动已生成的项目。维护模板时在模板目录独立更新锁，核对根环境与新项目的求值差异。

退出临时 shell 用 exit。停用自动加载用 `direnv deny .`，离开目录后检查并仅清理该项目可重建的 .direnv 和虚拟环境。nix-direnv 启用后可能在 .direnv 保存缓存及 GC 引用。不要手动删除 Store 路径，交给既有每周 GC 策略。仓库不为按需工具创建常驻 profile 或 result。

## 浏览器维护

Chrome 与 Helium 由 Home Manager 提供。Helium 使用[上游 Linux 发行版](https://github.com/imputnet/helium-linux/releases)，修改 pkgs/helium.nix 时同时核对版本、架构、发布资产摘要和固定哈希。每次更新复测桌面入口、Wayland、Zen 模式和沙箱，及时跟进 Chromium 安全更新。若 nixpkgs 新增维护良好的正式包，优先评估替换。不要复制旧登录状态。
