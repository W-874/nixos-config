# 计算机之间的 Tailscale 与 OpenSSH

先取得工作设备和数据跨网访问许可。若公司要求受管 tailnet、堡垒机或指定 VPN，就保留该边界，只在获批网络内使用下述 OpenSSH 基线。不同 tailnet 之间没有自动互联，不同时挂接、共享节点或转发企业子网。远程 shell 本身能运行程序、访问挂载目录，尤其注意 work-pc 的 NAS 和 work-vm 的共享目录。

## 拓扑与范围

```mermaid
flowchart TB
  C[官方控制面 · 登录、审批、设备发现、grants]
  C -.-> A
  C -.-> B
  C -.-> T
  A[home-pc] <-->|TCP 22| B[work-pc / 获准的 work-vm]
  A <-->|TCP 22| T[每台获准的 ThinkPad / Mac]
  B <-->|TCP 22| T
  A <-.-> R[官方 DERP · 直连失败时转发密文]
  R <-.-> B
  R <-.-> T
```

图中同框设备也互为对等端。每一对独立协商 WireGuard 直连，允许动态回退 DERP。无需公网 IPv4、映射或 VPS。无子网、出口、Serve、Funnel 或 Tailscale SSH。策略控制去向，OpenSSH 验证主机和用户。

| 设备 | 仓库与激活条件 |
| --- | --- |
| home-pc | 已有 NixOS 配置。若仍用 Fedora，按下文原生接入，切系统时单独注册 |
| work-pc | 本次执行机，NixOS。入网前需获批 |
| work-vm | 有配置，未确认仍在使用。仅获批且仍用时登记 |
| thinkpad-x280、thinkpad-x230、thinkpad-x61 | 各有 NixOS 配置。X230 的 LocalSend 保留在原网络 |
| thinkpad-x201、MacBook Pro 2019 T2 | 无主机目录。核实系统与硬件后新增，macOS 可原生接入 |

| 发起方 \ 目标 | 任一其他获批计算机 | 手机或未标记设备 |
| --- | --- | --- |
| 获批且有 `tag:computer` | 仅 TCP 22，双向同权 | 无 |
| 其他设备，包括 Xiaomi 15 和 iPhone 13 mini | 无 | 无 |

矩阵限 tailnet 新建连接。手表、NAS、路由器不登记。已登录 SSH 用户拥有其账户权限，单靠端口策略不能隔离该用户能读取的数据。

## 上线顺序

1. 在可信控制台保留旧代、第二条局域网会话和原策略副本。首次部署选两台已获批的机器。先验证公钥，再扩大范围。
2. 在官方 [Access controls](https://login.tailscale.com/admin/acls) 审阅 [策略](tailscale-policy.hujson)。它是独立网络的完整基线。默认 allow-all、现有 ACL、grants、多标签、共享授权均须逐项审核，允许规则会累加。删除不需要的广泛授权，不能靠追加窄规则抵消。现有受管网络由管理员合并，勿整份覆盖。`ssh` 为空。编辑器须通过同标签 TCP 22 正例、其他 TCP 端口、UDP 22 和非特权标签反例。`tag:unprivileged` 仅供反例，可以再用真实未标记手机所属账号做 deny 测试。仓库只校验策略结构，最终语义以控制台测试为准。
3. 启用设备审批，限制管理员、启用多因素认证。只有管理员能分配计算机标签。官方[标签](https://tailscale.com/docs/features/tags)改变节点所有权，取代个人身份，适合按设备管理；需保留个人审计身份时先与管理员确定其他策略。首次打标通常默认关闭节点密钥到期，逐台复核，移动机建议重新启用并设提醒。重新以用户登录可能丢标签，删除用户也不能替代撤销已打标节点。
4. 手动登记公钥并部署下述系统。用浏览器登录官方账号，逐台在 Machines 核实系统、归属、实际地址和唯一的设备 DNS 短名，审批后赋予 `tag:computer`。短名须与仓库名一致，解决重名后缀。两端均需标签。不要使用可复用 auth key，不克隆 `/var/lib/tailscale`、主机密钥或已登录的 VM 镜像。
5. 在目标控制台执行 `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`，通过独立可信渠道核对首次连接显示的指纹。若客户端选择其他算法，核实对应公钥。重装后先核实，绝不盲删 known_hosts。

## NixOS 首次启动

[模块](../modules/tailnet.nix) 默认关闭，六个主机各用一行 `workstation.tailnet.enable = true;` 选择加入。未获批的机器不要激活该配置，可先设 false。系统生成的别名只包含启用的目录名。以下是手动操作，在已核实目录名的目标上运行。

```fish
cd ~/nixos-config
set h (hostname)
test -f hosts/$h/configuration.nix; or echo 请停止并核对主机名
nix flake check --no-update-lock-file
sudo nixos-rebuild test --flake ".#$h"
systemctl status tailscaled tailscaled-set --no-pager
# 使用 Sparkle 时先完整启动新版，按下方共存章节验证 DNS
getent ahostsv4 controlplane.tailscale.com
sudo tailscale up --accept-dns=false --accept-routes=false --ssh=false
tailscale ip
tailscale serve status
tailscale funnel status
tailnet-doctor
# 完成审批、打标和双向验证后
sudo nixos-rebuild switch --flake ".#$h"
```

本次提交锁定的 nixpkgs `6aa7b2c` 提供 Tailscale 1.106.3。`tailscaled` 随 multi-user.target 启动，状态在本机持久化，正常重启无需重复 up。`useRoutingFeatures = "none"` 只避免模块额外设置转发和反向路径过滤。无 authKeyFile 时 extraUpFlags 不运行，因此用一次性 tailscaled-set 明确拒收 DNS、路由，清空发布路由和出口，禁用内置 SSH、Web 客户端及 Taildrop（后者由守护进程环境控制）。已有节点先在本地审查历史偏好、Serve、Funnel、外部控制面和路由用途，有冲突先让管理员处理，勿盲用 reset。首次 test 也会启动服务并写入持久偏好。

[默认 netfilter 模式](https://tailscale.com/docs/reference/netfilter-modes)会主动接受 tailscale0 的流量。保留它的反欺骗等规则。`openFirewall` 开 UDP 41641 供打洞。既有 sshd 在所有网卡开放 TCP 22、允许普通用户密码恢复且禁止 root 和键盘交互，物理网卡范围维持原状，**并非限定在私网**。接公网前另审上游和本地防火墙。不要把 tailscale0 加入 trustedInterfaces。

[独立 nft 表](../modules/tailnet.nft)在 daemon 启动前原子安装，失败则服务不起。input 优先级 -10 保留返回流量，仅允许两个 Tailscale 源前缀到 TCP 22 的新连接，forward 双向阻断。独立 hook 的 drop 不受 iptables 提前 ACCEPT 影响。未切换全局防火墙后端。禁止外部程序清空整个 ruleset，重载防火墙和 TUN 后复核该表。sshd 的 Match Address 同时约束 IPv4/IPv6，普通 RFC1918 LAN 保持原认证。若运营商或公司也用 100.64.0.0/10，这些来源也会要求公钥，且默认防欺骗策略可能阻断它们，先核实恢复通道。

## 身份与公钥

- 交互登录沿用 [YubiKey 指南](yubikey.md) 的 OpenPGP [A] 子密钥、pcscd、gpg-agent SSH socket 和 Qt Pinentry。系统不启动第二个 ssh-agent。Git 签名不变。用 `ssh-add -l` 检查指纹。部分 gpg-agent 组合与 `ssh-add -T` 存在兼容性问题，不以该命令作为通过条件。
- 若没有卡也要访问，每台来源机器单独持有受口令保护的身份。使用已有经核实的公钥，或由本人在该机本地另建，私钥永不离机。用 `ssh -o IdentitiesOnly=yes -i ~/.ssh/id_ed25519 work-pc` 选定实际身份。硬件身份可用导出的 .pub 指向 agent。
- [keys/default.nix](../keys/default.nix) 已登记 [yubikey.pub](../keys/yubikey.pub)。两把卡共用同一 OpenPGP Ed25519 认证子密钥，服务端只看见一个 SSH 身份。任一卡丢失都要同时撤销这份公钥，轮换两把卡并检查旧会话。若需分别撤销，应改为每卡独立子密钥。添加其他身份时只登记经核验的单行公钥，去掉设备序列号等注释。

### 逐卡验证

在仓库根目录每次只插一把卡。确认 `ssh-add -l` 与文件的 SHA256 指纹相同。每次使用新的临时目录和随机挑战，按提示输入 PIN、触摸硬件。签名由 SSH agent 完成，不需要导出私钥。以下命令只用于本地验签，保留 Git 原有签名方式。

```fish
set pub (realpath keys/yubikey.pub)
ssh-keygen -lf "$pub"
ssh-add -l
set d (mktemp -d)
head -c 32 /dev/urandom > "$d/challenge"
printf 'card %s\n' (cat "$pub") > "$d/allowed"
ssh-keygen -Y sign -f "$pub" -n tailnet-check "$d/challenge"
ssh-keygen -Y verify -f "$d/allowed" -I card -n tailnet-check -s "$d/challenge.sig" < "$d/challenge"
```

预期输出 `Good "tailnet-check" signature`，逐卡对照指纹。拔卡后用新挑战重试，若仍能签名，检查本地私钥副本或转发的 agent。不要上传 PIN、私钥、卡号或完整调试日志。

### 登录验收

激活后目标机执行 `ssh-keygen -lf /etc/ssh/authorized_keys.d/walker874`。在另一台已批准且有标签的客户端，核对主机指纹并指定公钥，禁用连接复用，避免旧会话影响测试。

```fish
tailnet-doctor work-pc
ssh -S none -o IdentitiesOnly=yes -i ./keys/yubikey.pub walker874@work-pc 'hostname; whoami'
```

反向换成另一台机器的短名。虚拟机测试只验证 sshd 接受这把公钥的认证请求，不持有可签名的私钥。以上真实登录才验证整条链路。

部署到所有接收端后，模块用 `from=` 限制这些新增授权的来源前缀。原有 `~/.ssh/authorized_keys` 仍可用于公钥登录，亦需单独审查和撤销。只向所有机器共同信任的身份开放此列表。异构目标用其真实账号手工追加经同样限制的公钥，目录权限 700、文件 600。无人值守部署应另设可撤销、限定命令及目标的服务身份和经审计的提权流程；本次不配免密 sudo、agent 转发或自动构建集群。

## Fedora 与 macOS

先按[官方 Fedora 安装页](https://tailscale.com/download/linux/fedora)添加与发行版对应的稳定仓库。下列命令假定使用 systemd，先审核现有 firewalld 区域、SSH 监听和系统策略。不要全局添加 ssh 服务或把隧道置为 trusted。

```fish
sudo dnf install tailscale openssh-server openssh-clients rsync jq
sudo systemctl enable --now tailscaled
sudo tailscale up --accept-dns=false --accept-routes=false --ssh=false
tailscale ip
```

Linux 异构机也需要防止自动规则绕过主机防火墙。Fedora 先安装 nftables 工具，在首次启动 tailscaled **之前**，复制已审阅的 `modules/tailnet.nft` 到 root 所有的 `/etc/tailnet.nft`。核实 `command -v nft`，用 `sudo systemctl edit tailscaled` 添加下段，随后 `sudo systemctl daemon-reload`。已有服务在本地维护窗口重启并核验，若 nft 不支持 destroy，停止入网，先升级或让管理员实现等价规则。防火墙需要时仅在隧道区域允许 TCP 22，物理网络可按许可放行 UDP 41641。

```ini
[Service]
ExecStartPre=/usr/sbin/nft -f /etc/tailnet.nft
Environment=TS_DISABLE_TAILDROP=true
```

macOS 使用[官方独立客户端](https://tailscale.com/docs/install/mac)，批准网络扩展，浏览器登录，在客户端关闭接管 DNS 和接收子网路由，不选出口。若版本有对应 CLI，可用 `tailscale set --accept-dns=false --accept-routes=false` 后核对。系统设置 → 通用 → 共享 → 远程登录，仅授权指定账户。先确认物理网卡入站有受管防火墙限制，否则不要开启。macOS 使用 utun，不能套用 Linux nft 文件或 Linux doctor。核查 `route -n get` 对真实节点地址的输出。

两种系统均先登记公钥，将下段置于有效 sshd_config 的末尾，先核查已有 Match 和 Include 顺序，避免在全局配置之前的片段中打开 Match。保留原终端，在控制台验证后再启用 Fedora 的 `sudo systemctl enable --now sshd`（已有服务用 reload），macOS 用新会话验证。仅在能满足授权和主机防火墙要求时打标。

```text
Match Address 100.64.0.0/10,fd7a:115c:a1e0::/48
  AuthenticationMethods publickey
  PubkeyAuthentication yes
  PasswordAuthentication no
  KbdInteractiveAuthentication no
  PermitRootLogin no
  AllowAgentForwarding no
  X11Forwarding no
  AllowTcpForwarding local
  AllowStreamLocalForwarding no
  GatewayPorts no
  PermitTunnel no
Match all
```

```fish
sudo /usr/sbin/sshd -t
read -P '已授权来源的真实 Tailscale 地址 ' src
sudo /usr/sbin/sshd -T -C user=(whoami),host=(hostname),addr=$src
```

## 短名、代理和诊断

NixOS 的 `Host` 来自启用清单。ProxyCommand 从 `tailscale status --json` 匹配唯一的 DNS 首标签及计算机标签，检查在线状态、IPv4 路由和来源，再用 nc 绑定该来源。普通 OpenSSH 继续核验短名对应的 host key。脚本不解析公网名称，不自动回退 LAN。当前要求两端有 Tailscale IPv4；仅 IPv6 时先核对 IPv6 路由，再用真实地址手工连接。用 `ssh -G work-pc` 检查用户配置中优先级更高的 Host、HostName、ProxyJump、ProxyCommand 和 ForwardAgent。LAN 恢复用已核对的 LAN IP 或单独的 LAN 别名。

MagicDNS 可在控制面保留，客户端无需接管 DNS。完整 .ts.net 名依赖正确解析；已部署 systemd-resolved 的机器可在获批后只给实际 tailnet 后缀配置 route-only 域并验证，当前不替换 NetworkManager 的解析链。异构客户端或尚无目录的节点可用显式映射。在 `~/.ssh/config` 的通用 Host 之前加入下列内容，**先替换尖括号**，一台目标一段，地址变化或重注册后复核。Fedora 登录 NixOS 的用户为 walker874，反向换为真实 Fedora 用户。

```sshconfig
Host work-pc
  HostName <控制台核对过的目标Tailscale地址>
  HostKeyAlias work-pc
  User walker874
  ForwardAgent no
  ForwardX11 no
  PreferredAuthentications publickey
```

### Sparkle 与 Tailscale 首次登录

work-pc 的首次登录曾长时间没有登录链接。Mihomo 1.19.34 启用了 TUN、Fake-IP 和 DNS 劫持，Sparkle 的 `controlDns: true` 使它从 `mihomo.yaml` 管理 DNS。系统当时把 controlplane.tailscale.com 解析为池内的 198.18.2.222。普通 curl 进入 Mihomo，内核能将这个合成地址还原成域名。tailscaled 的 HTTPS 套接字带有 `0x80000` 标记，SYN 经物理网卡发往合成地址，连接超时。普通 curl 成功不能验证这条路径。

| work-pc 观察到的优先级 | 实际作用 |
| --- | --- |
| 5210、5230、5250 | 匹配 0x80000/0xff0000，依次查 main、default，均未命中则 unreachable |
| 5270 | 查询 Tailscale 表 52 |
| 9000–9010 | Mihomo 策略路由，包括查表 2022 |

**自动部署。** 启用公共 tailnet 模块并安装仓库的 Sparkle 后，NixOS 提供 `/etc/sparkle-tailnet-dns`。系统激活本身不写正在运行的 GUI 配置。请完全退出旧的 Sparkle（含托盘），再从新系统启动。新装机器照常首次启动即可。单实例主进程先生成完整默认文件，再在迁移、缓存及生成运行配置之前同步。无需安装额外工具、手改订阅或添加 JS 覆写。此启动集成仅适用于仓库打包的版本，注意旧自启动项是否固定在旧 store 路径。

[域名声明](../pkgs/sparkle-tailnet-dns.nix)和[同步工具](../scripts/sparkle_dns.py)只管理 `mihomo.yaml` 的 `dns.fake-ip-filter`。默认 blacklist 保留原顺序，补齐 `+.tailscale.com`、`+.tailscale.io` 和 `+.ts.net`。rule 模式将对应的 `DOMAIN-SUFFIX,…,real-ip` 提到最前，避免被 MATCH 或更宽规则截获。whitelist 语义相反，工具提示并跳过。关闭 controlDns、关闭 DNS、redir-host 时不改变模式或订阅。此时应由实际 DNS 管理者确认控制面能得到真实地址。参见 [Mihomo 的 DNS 规则](https://wiki.metacubex.one/config/dns/#fake-ip-filter-mode)。

不接管配置目录，不编辑自动生成的 `work/config.yaml`。内容无变化时不写盘；需要修改时加锁、核对无关配置语义并在同目录原子替换，保留属主、组和权限。解析失败或文件变动时不覆盖原文件。YAML 重新序列化可能改变排版。GUI 缓存从修复后的配置加载，正常退出及订阅更新沿用该配置。若用户手动改动 DNS 或恢复旧备份，下一次完整启动再核对，无轮询。回滚系统不会移除已经写入的条目；确需撤销时先停用同步并退出 GUI，再根据自己的备份仅撤销新增条目。

**只读验收。** 先用普通用户运行，下列命令不会发起登录。未登录时 doctor 会先检查 DNS，再报告登录状态。示例查询所有 IPv4 答案，实际地址会变化，不要写死。

```fish
getent ahostsv4 controlplane.tailscale.com
ip rule
for addr in (getent ahostsv4 controlplane.tailscale.com | awk '{print $1}' | sort -u)
    ip route get $addr
    ip route get $addr mark 0x80000
end
tailscale status
tailnet-doctor
```

在 work-pc 的默认模式下，persistent 和 runtime 均应显示 filters=OK。检查 controlplane、login、log 三个域名的答复均在当前 Fake-IP 池外，带标记路由应有可用出口。表 52 用于对等流量，外层控制连接不应再次进入 tailscale0。应用未运行时磁盘上的 runtime 可能是旧快照。不要公开完整配置和状态输出。

**恢复。** 若持久配置已正确而运行配置缺规则，先完整退出再启动新版 Sparkle，等待内核重载并复查。若 YAML 损坏，退出后本地修复或从可信备份恢复。只在 Sparkle 已完全退出时可用普通用户手动执行 `/etc/sparkle-tailnet-dns sync "$HOME/.config/sparkle"`（自定义 XDG 路径按实际调整）。如果 DNS 已恢复而首次登录仍卡住，保留本地通道，确认允许中断后再手动重启 tailscaled 并重试首次登录。已认证且正常的节点无需重新登录。不要清空缓存、改 fwmark、删路由、关闭 TUN 或绕过公司策略。

### 其余网络检查

```fish
tailnet-doctor
tailnet-doctor work-pc
ip -4 rule
ip -6 rule
ip -4 route show table all
ip -6 route show table all
ip link show tailscale0
read -P '目标 Tailscale IPv4 ' dst
ip route get $dst ipproto tcp dport 22
tailscale ping --c=5 $dst
tailscale netcheck
systemctl show tailscaled-set -p Result
sudo (nix build --no-link --print-out-paths --no-update-lock-file .#nixosConfigurations.work-pc.pkgs.nftables)/bin/nft list table inet workstation_tailnet
sudo iptables -S INPUT
sudo iptables -S ts-input
```

- 先检查 daemon、审批、标签、密钥到期、`tailscale ip` 和两端 SSH 公钥。doctor 只读取本机，指定目标时额外发送 Tailscale ping 和 22 握手；不保存 host key，不证明登录成功。不要公开完整状态、prefs、订阅或调试日志。nft 后端可能没有 ts-input，改看实际 nft 表。检查 IPv6 用 `ip -6 route get`。
- 数值越小的 rule 越先处理。常见 Tailscale 表为 52，以实际输出为准。目标应走 tailscale0 且 src 属于本机。若进入 mihomo，检查 auto-route、auto-redirect、严格路由、fwmark 和地址重叠。只在获准的 Sparkle 本地覆写中将**已核实的单个节点** /32 或 /128 追加到 `tun.route-exclude-address`，保留原列表；规则层仍代理时才在兜底之前追加对应 `IP-CIDR,<实际地址>/32,DIRECT,no-resolve`。DNS 冲突优先用上述短名机制，确需域名再仅对真实后缀审核 fake-ip-filter。不要排除整个 CGNAT、覆盖订阅、绕过企业代理或硬改全局默认路由。无效则移除新条目，恢复覆写备份并复测。
- 首包经 DERP 后转直连很常见。长期中继时查 netcheck 的 UDP、映射变化和区域可达性，按[官方防火墙说明](https://tailscale.com/docs/reference/faq/firewall-ports)核查控制面与 DERP HTTPS、STUN UDP 3478、对等 UDP 及上游 NAT。内层走 tailscale0 仍可能有外层 UDP 被 TUN 接管，比较接口流量与直连结果，请管理员处理受限出口。不需要端口映射。
- 在 Wi-Fi、热点、有线、TUN 重载和休眠唤醒后重复上述检查，同时验证普通网页、局域网、DNS、代理分流和双向新 SSH。系统自动重连不保证已有 TCP 会话存活，长任务放 tmux。若 nft 表丢失，暂停访问，在本地查明清表来源并修复后重启 tailscaled，复核再使用。

## 双向验收与文件传输

先核对指纹，手动完成首次连接，再尝试批处理。家中运行第一组，公司运行第二组，传输数据先确认许可。

```fish
tailnet-doctor work-pc
ssh work-pc 'hostname; whoami'
ssh -N -L 127.0.0.1:8080:127.0.0.1:8080 work-pc
# 在另一终端访问本机 127.0.0.1:8080，Ctrl-C 结束隧道
```

```fish
tailnet-doctor home-pc
ssh home-pc 'hostname; whoami'
sftp home-pc
# 仅对获准的文件操作，先审查 dry-run
rsync -avn ./docs/ home-pc:~/tailnet-docs/
scp ./README.md home-pc:~/tailnet-README.md
```

Fedora 可在仓库执行 `bash scripts/tailnet-doctor.sh work-pc`，需要 jq、iproute2、OpenSSH、systemd、awk 和 Tailscale。X280 上对已批准且在线的节点逐一执行，其他机器再各自运行 `ssh thinkpad-x280 hostname`。X201 建立配置或显式别名后再加入。

```fish
for h in home-pc work-pc thinkpad-x230 thinkpad-x61
    tailnet-doctor $h; and ssh $h hostname
end
```

## 远程构建与代际切换

SSH 决定谁能登录。Nix 守护进程另行检查导入路径的签名。仓库当前只信任官方缓存公钥，trusted-users 仅 root，CERNET 是替代源。Secure Boot 的 UKI 签名又是独立机制。不要把 SSH 公钥、Nix 签名公钥、UKI 证书混用。

1. 先在可信构建端按组织流程准备专用 Nix 签名密钥，私钥置于仓库和 store 外的 root 专用位置。核实公钥后在目标机本地配置 `nix.settings.trusted-public-keys = [ "<真实名称:Base64公钥>" ];`，替换占位符并保留官方密钥，部署后用 `nix config show trusted-public-keys` 核查。信任签名者等于授权其提供可运行系统。若没有可信签名链，先在目标本地构建，禁止跳过签名或扩大 trusted-users。
2. home-pc 使用支持 flakes 的 x86_64-linux Nix，Fedora 也可做构建端。使用同一受审提交和锁。先核实签名文件、构建输出和剩余空间，以下每步失败都停下排查。

```fish
cd ~/nixos-config
nix flake check --no-update-lock-file
read -P '受保护的 Nix 签名私钥绝对路径 ' signingKey
for h in thinkpad-x61 thinkpad-x230
    set out (nix build --no-update-lock-file --print-out-paths --out-link "result-$h" ".#nixosConfigurations.$h.config.system.build.toplevel"); or break
    sudo nix store sign --recursive --key-file "$signingKey" "$out"; or break
    nix copy --to "ssh://walker874@$h" "$out"; or break
    ssh $h "nix store verify -r '$out'"; or break
    echo $h $out
end
```

3. 先单台 test，再另开会话检查，最后 switch。以下使用锁定版 nixos-rebuild 支持的交互提权参数。非 NixOS 构建端可从同一 flake 的 `.#nixosConfigurations.work-pc.pkgs.nixos-rebuild` 获取命令。若重新求值得到不同输出，重新审核、签名和复制。

```fish
set h thinkpad-x61
nixos-rebuild test --flake ".#$h" --target-host "walker874@$h" --sudo --ask-elevate-password
ssh $h 'hostname; readlink -f /run/current-system; systemctl is-active sshd tailscaled'
nixos-rebuild switch --flake ".#$h" --target-host "walker874@$h" --sudo --ask-elevate-password
```

也可在目标本地对同一提交执行 `sudo nixos-rebuild test --flake ".#thinkpad-x61"`，核对后改用 switch。只有已复制的路径时，可以在目标执行以下命令，核实路径与目标名称、启动分区、旧代及备用控制台后再更新 profile。

```fish
read -P '已签名且验证过的目标 toplevel 绝对路径 ' out
sudo nixos-rebuild list-generations
sudo "$out/bin/switch-to-configuration" test
# 新会话验证通过并确认持久化后
sudo nix-env --profile /nix/var/nix/profiles/system --set "$out"
sudo "$out/bin/switch-to-configuration" switch
```

X61 已限 max-jobs=1、cores=2 并启用 LZ4 ZRAM。优先在主力机构建，慢机接电、检查 `df -h /nix /boot`、保留旧代，逐台传输。网络中断先检查目标实际代际，重新执行 nix copy 会复用已有路径。test 未持久化时可从旧启动项重启；已切换时按下文回滚。远程切换可能重启网络，首次操作必须有现场恢复途径。[home-pc 签名引导](../modules/secure-boot/README.md)另行核验。

## 维护、撤销与回滚

- 新机按 README 新建主机目录，启用模块，纳入 Git，执行检查、认证、审批、打标及公钥部署。已有设备部署更新后获得新短名。删除某一台的设备公钥并在所有接收端重新部署即可撤销该身份，同时清理手工授权及旧会话。若还持有通用 YubiKey，阻止该机器联网需撤销节点本身。
- 丢失或退役时立即在 Machines 禁用或移除节点，必要时撤销用户会话和相关凭据，再清除标签、授权、别名及主机目录。离线目标重新上线前补部署。旧代可能恢复已撤销公钥。不要为恢复身份复制其他节点状态。
- 获准的工作站可按公司电源策略保持交流供电时不自动挂起，保留锁屏、凭据要求和磁盘加密。确认 NetworkManager 的获准连接能在登录前自动激活，sshd 与 tailscaled 为系统服务。实际测试锁屏、冷启动、断网恢复和证书到期。需要人工解锁磁盘、门户认证、用户会话内代理或 YubiKey 时无法保证无人值守。休眠、关机、虚拟机宿主离线期间均不可达。
- 回滚先保留 LAN/现场通道，在控制面隔离节点。test 阶段可运行 `sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch` 恢复当前持久代。switch 后先检查 `sudo nixos-rebuild list-generations`，确认上一代正确再 `sudo nixos-rebuild switch --rollback`；无法连接从启动菜单选旧代。核查 UKI、网络、登录与 SSH，必要时恢复本地改过的 SSH、Fedora drop-in 和代理覆写。系统回滚不还原控制面和持久偏好。
- 永久退出可在仍有客户端时手动 `sudo tailscale down`，确认退役才 logout。禁用模块并重建，确认服务已停。独立 nft 表在无 tailscale0 时无效，重启消失；也可在确认服务已停后用 nft 删除 `inet workstation_tailnet` 这一张表，绝不清空全部规则。恢复受审的原控制策略前检查是否会重新放开全部端口。源码通过 git revert 回退单独提交，保留个人修改。
- 回归验证使用 `git diff --check`、`git diff --cached --check`、`nix flake check --no-update-lock-file`。有 KVM 的 Linux 另跑 `nix build --no-link --no-update-lock-file .#tailnet-vm`。虚拟机不登录真实网络，以 veth 模拟隧道并模拟上游提前 ACCEPT。它验证启动和过滤，不能替代真实审批、跨 NAT、代理、睡眠恢复及登录测试。
