# SES 迁移前的桌面功能基线

2026-12-22 在 home-pc 采集。NixOS 27.05，运行第 3 代，开机进入第 2 代。niri 26.04、Dux Modular Shell（DMS）2.1.2、Quickshell 0.3.2。本文只记录现状，不安装 SES。其他主机共享模块，硬件与每个用户的状态需另查。

**证据等级**　「运行」表示服务、进程、IPC、图层或总线所有者可见。「配置」表示入口、实现或设置存在，未触发实机操作。「安装」仅确认提供程序。「待验」包含硬件缺失、注册失败与尚未测试的行为。没有读取剪贴板条目、窗口标题、通知正文、搜索记录、无线网络名称或账户数据。

## 接管顺序

1. 先保住登录和锁屏的独立恢复路径。greetd 依赖 DMS Greeter，图形会话的锁也调用 DMS。退出登录器或删除 Shell 前要分别验证冷启动、解锁、注销返回和 TTY 恢复。
2. 先保存 niri 的键盘导航与主题输入。移除 home/niri.nix 内的 DMS 源依赖前需提供独立绑定。仅删 include 会连终端键、切窗和大部分布局键一起丢失。
3. 在隔离测试会话中分阶段交接通知、托盘、Polkit、网络认证、剪贴板与屏保接口。每个接口核实实际所有者，避免两个代理争抢。验证失败时返回现有代际与用户配置。
4. 最后才比较面板、样式和动效。先检查 IME、Portal 分享、睡眠恢复、硬件键、旧显示器拔除和无电池场景。

## 登录与后台服务

|功能及证据|实现、配置和接口|DMS 关联与 SES 验收|
|---|---|---|
|登录，运行|modules/dms.nix → services.displayManager.dux-greeter → greetd.service。VT1、dms-greeter 账户、dms-greeter-start、dms-greeter --command niri，PAM 有 dms-greeter|直接。独立登录会话。nixpkgs 的 dux-greeter.nix 从 configHome 取 dms 或旧 DankMaterialShell 设置、会话和颜色，可复制壁纸及主题到 /var/lib/dms-greeter。不要同步缓存或假设替换用户服务就会替换登录器|
|用户 Shell，运行|modules/dms.nix → programs.dux-shell.systemd，dms.service 运行 dms run --session，启动 Quickshell。PartOf、After、Requisite 对应 graphical-session.target，Type=notify，Before=tray.target，失败重启|直接。保留会话退出清理、后台就绪通知、托盘先于依赖它的应用。实测 tray.target inactive，Watcher 仍存在，不能只查 target|
|隐式模块，配置|锁定 nixpkgs 的 nixos/modules/programs/wayland/dux-shell.nix 加入 Quickshell、matugen、cava，默认启用 AccountsService、I²C 和 graphics。modules/dms.nix 另开 UPower、power-profiles-daemon，并安装 cliphist、qt6.qtwayland|间接。accounts-daemon、upower、power-profiles-daemon 在运行。移除模块前单独保留需要的选项，复核 DDC 权限。desktop.nix 也声明 graphics|
|合成器与兼容，运行|modules/desktop.nix 启用 niri、Xwayland、D-Bus、RTKit。niri.service、xwayland-satellite 和 Xwayland 进程可见。home/niri.kdl 设置 XDG_CURRENT_DESKTOP=niri|独立。保留原生 Wayland 与 X11 应用、焦点激活和 XDG autostart|
|Portal 与文件，运行|xdg-desktop-portal、GNOME、GTK、document 与 permission store 用户服务。/etc/xdg/xdg-desktop-portal/niri-portals.conf 默认 gnome 和 gtk，Access、Notification 选 GTK，Secret 选 gnome-keyring。GVfs 在运行，desktop.nix 提供 Thunar、Tumbler、udisks2|基本独立。Portal 的通知后端与桌面通知总线是两层。复验文件对话框、密钥环、外接盘、屏幕共享和 PipeWire 流|
|认证与密钥环，运行及异常|desktop.nix 启用 Polkit、GNOME Keyring、polkit_gnome。XDG 自启 GNOME 认证代理，进程存在。DMS 的 Services/PolkitService.qml 也尝试注册，日志中出现注册失败。org.freedesktop.secrets 属于 GNOME Keyring|部分。不能断言 DMS 正在处理提权。保留单个有效代理并实际测试。modules/yubikey.nix 的 GPG SSH 代理、pcscd、Pinentry Qt 独立，gcr SSH 代理关闭|
|网络，运行|modules/core.nix 的 NetworkManager、account.nix 的 networkmanager 组。DMS 日志显示使用 NM 后端并有注册记录，Services/DMSNetworkService.qml。原基线为 Clash Verge。当前 modules/sparkle.nix 使用 Sparkle 和带网络权限的 Mihomo，新配置默认开启 TUN，待实机验证|控制中心依赖 DMS。验证联网、断开、Wi-Fi 密码请求、VPN 和托盘，不能仅显示网络图标。未测试重新认证|
|蓝牙，待验|配置了 bluetooth 控件，本机 bluetooth.service inactive，DMS 日志报告 BlueZ manager 不可用|界面依赖。提供不可用状态，另在有 BlueZ 的设备验收配对、信任、音频切换及认证|

## 面板、搜索和窗口

证据来自 dms ipc call settings get barConfigs、controlCenterWidgets、dockConfigs、widget list、bar status index 0、niri msg -j layers 及锁定包的 QML。实际层有 Top 的 dms:bar、Background 的 quickshell 和 dms:desktop-input。

|区域|全部已启用的配置项，按序|保留行为|
|---|---|---|
|主栏左|launcherButton、workspaceSwitcher、focusedWindow|启动器、当前输出的工作区及焦点标题，处理空工作区和长标题|
|主栏中|music、clock、weather|媒体状态和控制、时间和天气。music 在配置内，采样的 widget list 未列出它。天气获取及播放时可见性待验|
|主栏右|systemTray、clipboard、cpuUsage、memUsage、notificationButton、battery、controlCenterButton|托盘菜单、剪贴板、资源占用、通知计数和电源。无电池时允许隐藏|
|控制中心|user、settings、lock、power、brightnessSlider、volumeSlider、wifi、bluetooth、audioOutput、audioInput、darkMode、nightMode、doNotDisturb、idleInhibitor、battery、diskUsage、runningApps、edit|18 项均启用。测试编辑布局、输入输出选择、亮度、运行应用、磁盘及电源。控件存在不保证本机有硬件|
|其他|一个顶栏，所有屏幕，非自动隐藏。Dock 禁用且隐藏。desktopWidgetInstances 为空，plugins list 无可用插件，plugins.lock.json 的 plugins 为空|不要求常驻 Dock 或第三方小组件。保留全屏、多屏和热插拔下的布局|

- **托盘，运行，直接依赖**。Quickshell 拥有 org.kde.StatusNotifierWatcher 和 StatusNotifierHost。CC Switch 的 modules/cc-switch.nix 显式引入 libayatana-appindicator。验证菜单、滚轮、激活以及 Shell 重启后图标重新注册。
- **搜索，配置，直接依赖**。spotlight 与 spotlight-bar 两种入口。launcherStyle 为 full，回车 launch，历史开关开，插件顺序和可见性没有自定义覆盖。Services/AppSearchService.qml 和 Modals/DLauncherV2 的 ActionPanel、LauncherContextMenu 处理应用及 Desktop Actions。扫描系统和用户 profile 中 10 个含动作段的 desktop 文件。应保留关键字、动作菜单、参数、图标、终端程序和启动反馈。Fuzzel 已配置在 home/fuzzel.nix，没有接管当前快捷键。
- **隐式启动入口**。有 app-dms-* 的用户 scope。包提供 dev.duxlabs.shell.desktop、dms-open.desktop 和 dev.duxlabs.shell.notepad.desktop，分别调用 dms run、dms open %u、dms ipc call notepad openFile %f。当前 dms 协议由 dms-open 处理，HTTPS 默认 Chrome。退出 DMS 前审查 MIME、URI 和笔记入口。
- **niri，运行，部分依赖**。home/niri.kdl 静态部分包括关闭热角、NumLock、透明背景、默认半宽、1/3、1/2、2/3 预设、圆角动画、阴影、prefer-no-csd、quickshell backdrop 规则、跳过启动快捷键提示和允许无效 serial 激活。niri msg 的 outputs、layers、workspaces、windows 可读，SES 可用 NIRI_SOCKET 和 event-stream 跟踪焦点、标题和工作区，断线重连时重新取全量状态。
- **规则，配置**。GNOME 应用裁圆角，pavucontrol、控制中心和连接编辑器平铺，计算器、Blueman、Portal、Firefox 画中画与 Zoom 浮动，Steam 通知右下且不抢焦点。Alacritty 等关闭背景边框。DMS 另将自己的两个 app-id 设为浮动和不透明。SES 的窗口类型、键盘焦点和层级需单独验证。

## niri 的可写片段及按键合同

home/niri.nix 从 osConfig.programs.dux-shell.package.src 的 core/internal/config/embedded/niri-binds.kdl 替换终端为 alacritty。Home Manager 在 linkGeneration 后仅对空缺且非符号链接的 binds.kdl 播种。当前文件与 Store 种子逐字节一致。升级不会强制刷新已存在的绑定。

home/niri.kdl 在末尾可选加载 ~/.config/niri/dms/ 下八个文件。colors.kdl 管理焦点、阴影和插入色，layout.kdl 设置 4 px 间距、2 px 边框及焦点宽度、16 px 裁圆角，alttab.kdl 设置切换高亮，binds.kdl 提供主要快捷键，outputs.kdl 记录显示模式，cursor.kdl 设置 Bibata-Modern-Classic 24，input.kdl 启用触摸板点按、自然滚动和打字禁触，windowrules.kdl 管理 DMS 窗口。另有 wpblur.kdl，但主文件没有直接 include 它。缺少可选文件仍可能通过语法检查。

下表中省略的命令前缀为 `dms ipc call`。实际 binds.kdl 共有 42 条直接 spawn dms 调用。配置已核对，没有逐键触发。

|快捷键|目标或行为|
|---|---|
|Mod+Space、Alt+Space、Mod+Shift+Slash|spotlight toggle、spotlight-bar toggle、keybinds toggle niri|
|Mod+A、D、M、Y、逗号|control-center toggle、dash toggle、dash toggle media、dash toggle wallpaper、settings focusOrToggle|
|Mod+V、Mod+Shift+C、Mod+Ctrl+N|clipboard toggle、color-picker toggle、notifications toggle|
|Mod+N、Mod+Shift+N|notepad toggle、notepad toggleExpand|
|Mod+X、Mod+Alt+L、Mod+Alt+I、Mod+Alt+N|powermenu toggle、lock lock、inhibit toggle、night toggle|
|Ctrl+Alt+Delete、Ctrl+Alt+M|processlist focusOrToggle|
|Mod+Shift+W、Mod+Alt+R、Mod+P|window-rules toggle、workspace-rename open、原命令 dms ipc outputs cycleProfile（没有 call，实际切换待验）|
|Print 或 XF86Launch1，配 Ctrl 或 Alt|dms screenshot，默认区域、Ctrl full、Alt window。独立 CLI，非 IPC call|
|XF86 音量、静音、麦克风|audio increment/decrement 3、mute、micmute。Ctrl+音量使用 mpris increment/decrement 3|
|XF86 播放、暂停、上一首、下一首|mpris playPause、previous、next|
|XF86 亮度和触摸板|brightness increment/decrement 5。TouchpadOn/Off 只调 niri showTouchpadOsd，Toggle 执行 niri msg action toggle-touchpad。检查锁屏下硬件键权限|

原生 niri 操作虽不调用 DMS，也大多位于同一份生成文件。Mod+T/Return 启动 Alacritty，Mod+O/Tab 概览，Mod+Q 或 Alt+F4 关闭，Mod+F 最大化列，Mod+Shift+F 全屏，Mod+Shift+T/V 浮动和切焦，Mod+W 标签列。Mod+方向或 HJKL 聚焦，Shift 移动，Ctrl 跨屏，Mod+数字选工作区、加 Shift 搬列。保留滚轮、PageUp/Down、列合并拆分、R 预设、C 居中和加减号 10% 调整。Mod+Escape 切换快捷键抑制，Mod+Shift+P 关屏，Mod+Shift+E 退出。主 KDL 独立定义 Alt+Tab 按输出切窗、Alt+反引号按应用切窗，Shift 反向。

## 设备、媒体和会话验收表

|功能及证据|实现、配置和接口|DMS 关联与验收|
|---|---|---|
|壁纸和多屏，运行及待验|niri msg -j outputs 与 outputs.kdl 均为一块 HDMI-A-1，2560×1440，143.981 Hz，缩放 1，原点 0,0，VRR 关闭。DMS wallpaperFillMode 为 Fill，后台有 quickshell 层。home/niri.nix 安装 swaybg|DMS 管理壁纸选择和输出配置，未见 swaybg 常驻。验证缩放、每屏壁纸、排列和切换配置。未测试第二块屏幕，图片资产不进 Git|
|声音，运行|desktop.nix 的 PipeWire、Pulse 兼容、ALSA 和 WirePlumber 均有相应配置，pipewire、pipewire-pulse、wireplumber 服务运行。Services/AudioService.qml、PipewireAudioBackend.qml，控制中心设备选择，另装 pavucontrol|后端独立，面板与 OSD 依赖 DMS。复验输出、输入、静音、默认设备、每个应用流音量和设备热插拔。未改真实音量|
|媒体，运行|会话总线存在 org.mpris.MediaPlayer2.*，Services/MprisController.qml，playerctl 已装|DMS 负责媒体面板和媒体键，保留活动播放器选择、播放控制、单独音量与无播放器空态|
|电源和亮度，运行及待验|UPower、power-profiles-daemon 运行，DMS 日志显示 DDC 后端初始化。/sys/class/backlight 与 power_supply 无设备，brightnessctl 已装|后端与界面分离。桌面机不应伪造电量。另机验证电池阈值、内屏背光、外屏 DDC 和电源策略切换|
|OSD，配置|settings 的 osd*Enabled 已开系统音量、媒体音量、亮度、空闲抑制、麦克风静音与音量、CapsLock、NumLock、输入法、触摸板、音频输出。关闭媒体播放、键盘布局、电源模式和工作区提示|直接。保留现有开关与锁屏时不泄漏内容的行为，显示效果待验|
|通知，运行|org.freedesktop.Notifications 属于 Quickshell。历史开，7 天、最多 50 条。低和普通超时 5000 ms，紧急 0。DND 当前关闭，分享时勿扰和允许紧急通知开启|直接。保留弹窗、操作按钮、关闭原因、历史清理、计数与分享隐私。未读取内容|
|剪贴板，运行|DMS 日志确认管理器初始化，Services/ClipboardService.qml 通过 DMSService 订阅 clipboard。界面 compact，点击与回车自动粘贴均关闭。cliphist、wl-clipboard 已装，未见独立 cliphist 常驻|直接。验证文本、图片、选择恢复、删除和敏感内容处理。不要误以为安装 cliphist 就有历史采集|
|截图、录屏、取色，配置及安装|快捷键走 dms screenshot 和 color-picker。niri 原生截图路径为 ~/Pictures/Screenshots，不能据此推断 DMS 保存位置。grim、slurp、satty、wf-recorder、hyprpicker 已装|直接入口要替换。未见相应录屏快捷键，未测试保存、剪贴板、编辑、取色或 Portal 录屏|
|锁屏，配置|lock lock，org.gnome.ScreenSaver 属于 DMS，org.freedesktop.ScreenSaver 属于 niri。锁屏组件为 lock_clock、lock_auth、lock_notifications、lock_status。hyprlock 已启用但未作为当前锁键入口|直接。验证 PAM、锁屏通知隐私、失败重试、所有输出遮挡与登录恢复，不把登录 Greeter 当作会话锁|
|空闲、待机和会话，配置|Services/IdleService.qml 使用 logind。交流与电池的关屏、锁定、挂起、锁后关屏超时均 0，lockBeforeSuspend 和 lockAtStartup 均 false，抑制当前关闭。hypridle.service enabled 但 inactive|直接。记录现状不代表建议关闭安全措施。电源菜单、手动锁屏和 niri 退出要分别验证。未实测挂起、休眠到磁盘、重启、关机或唤醒。勿引入重复计时器|
|主题与字体，运行及配置|~/.config/dms/settings.json 的主题 dynamic、matugenSpec=dms。GTK、Qt5ct、Qt6ct 模板开，GTK 3/4 有 dank-colors.css，未确认应用实际载入 Qt 主题。home/alacritty.toml 导入同目录可写的 dank-theme.toml。modules/fonts.nix 及 fc-match 确认 MiSans 与 JetBrainsMono Nerd Font，另有 Sarasa、Noto CJK、Emoji|动态色、夜间、光标与终端配色间接依赖。保留调色生成或提供静态回退，验收 GTK、Qt、终端与图标。adw-gtk3、Papirus、nwg-look 安装不代表选用|
|中文，运行|modules/input-method.nix 开 Fcitx5 Wayland 前端、GTK 与 Rime，XDG 自启，Fcitx5 和 IBus 兼容总线可见，fcitx5-remote -n 返回 rime。home/rime.nix、home/rime/*.yaml 提供万象、小鹤双拼及锁定语法模型|输入独立，OSD 和 Shell 搜索框相关。验收中英切换、候选定位、拼音预编辑、回车选词和中英文搜索，用户词库不进 Git|
|图形，运行|hosts/home-pc/configuration.nix 的 latest 内核、NVIDIA stable 驱动和开放模块，实测 RTX 5070、620.85.02、nvidia_drm modeset=Y。desktop.nix 的 NIXOS_OZONE_WL=1，home/applications.nix 的 Chrome Wayland 参数|驱动独立。验证分数缩放、硬件加速、Xwayland 窗口、Portal 捕获与多屏帧率，不强制其他设备使用 NVIDIA|

## 复查方法

在目标图形会话运行以下只读检查。不要导出整个 session、设置、窗口列表、环境或日志。IPC 返回值依版本和当前硬件而变。仓库未发现其他直接启动 DMS 的自定义服务或脚本。检查范围还包括用户 systemd、常用自启与本地脚本目录，不覆盖第三方应用内部逻辑。

```bash
niri validate
niri msg -j layers | jq 'map({namespace,layer})'
niri msg -j outputs | jq 'to_entries | map({port:.key,mode:.value.current_mode})'
systemctl --user is-active niri dms pipewire pipewire-pulse wireplumber xdg-desktop-portal
systemctl --user show dms -p After -p Before -p PartOf -p Requisite
systemctl is-active greetd NetworkManager bluetooth upower power-profiles-daemon polkit
dms ipc call settings get barConfigs | jq 'map({enabled,leftWidgets,centerWidgets,rightWidgets})'
dms ipc call settings get controlCenterWidgets | jq 'map(select(.enabled) | .id)'
dms ipc call notifications getDoNotDisturb
dms ipc call inhibit status
dms ipc call plugins list
fcitx5-remote -n
```
