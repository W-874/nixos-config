# 复用已有 systemd-boot

仅在需要的主机导入本目录。参见 ../../hosts/home-pc/configuration.nix。

- standard 启用 NixOS 原生 systemd-boot，主机自行配置分区和 EFI 变量权限。
- secure 暂不支持，求值时拒绝启用。该模式需要独立解决引导器自身的签名、更新和恢复。
- secure-external 使用外部已受信的 systemd-boot，只发布自己的 Type #2 UKI。禁用 GRUB、内置 systemd-boot 安装和 systemd-boot-update。manageSystemdBoot 必须为 false。

## 前提

当前实现面向 x86_64、独立 FAT XBOOTLDR、UUID 根设备、root=fstab、单一 initrd 及默认 system profile。
不处理特化配置、附加 initrd 或 initrd secrets。ESP 由主机单独声明。home-pc 以 rw、umask=0077 将它挂到 /efi。
Fedora 的 /boot/efi 会遮蔽同名的 /boot/EFI，禁止从该路径写 UKI。维护时用非递归 bind 暴露
真正的 /boot，并检查 EFI/Linux 与 XBOOTLDR 的设备号。EFI 变量必须可读。

my.secureBoot 选项包括 prefix、mount、uuid、partuuid、rootSubvolume、key、cert、fingerprint、
keep（含选中代，默认 3）、reserveMiB（默认 256）。fingerprint 为 db 证书 DER 的 SHA-256 十六进制值。
证书和私钥必须是 root 独占的普通文件，父目录禁止其他用户写入。不要将私钥放入 Flake 或 Store。
保留 Fedora 上的原密钥及安全离线备份。持有 db 私钥的系统 root 具有签署固件信任镜像的能力。

## 构建与发布

system.build.uki 是独立的未签名验证产物，禁止直接复制到启动分区。external.installHook 在系统构建完成后
读取该代 boot.json、fstab 和 init，使用固定的 ukify 与 stub 重新封装，加入代号及靠后的排序键。
这样 toplevel 无需依赖引用自身的 UKI。运行时检查当前 profile、闭包、Secure Boot、Setup Mode、
db 证书、挂载设备和空间。使用 sbsign 写入同一分区的非 .efi 临时文件，再通过 sbverify 和 PE 各节
比对后同步、重命名。FAT 无日志，突然断电仍可能需要文件系统修复。

每代在 /nix/var/nix/gcroots/nixos-uki/<prefix>/ 下有独立闭包引用，在 /var/lib/nixos-uki/<prefix>/
下有摘要记录。仅清理同时具备记录、匹配摘要及引用的旧文件，先同步删除镜像，再解除引用。
选中代加上其他代中编号最高的 keep-1 个构成保留集。发布前须额外容纳一份新签名镜像。
清理 profile 历史不会立即破坏这些镜像，但已删除的 profile 代号无法直接用 --rollback 找回。
若代号被复用或摘要冲突，先人工核查，脚本不会覆盖。不要手工清除这些 GC roots。
签名失败时旧镜像保留。若 profile 已前移，重新部署成功前不要假定新代已经可启动。

## 日常操作

在 NixOS 的 ~/nixos-config 中执行，以下命令不用于 Fedora。

```fish
sudo nixos-rebuild boot --flake .#home-pc
# 或立即切换并发布
sudo nixos-rebuild switch --flake .#home-pc
sudo nix-env -p /nix/var/nix/profiles/system --list-generations
sudo bootctl --esp-path=/efi --boot-path=/boot list
```

开机按住空格调出 systemd-boot，手选目标代。回退可先选旧 UKI 启动，再运行
`sudo nixos-rebuild boot --rollback`。回退后仍按代号手选，脚本不改外部默认项，
也不把较旧代改名为最新代。home-pc 当前 EFI 默认模式为 nixos-home-pc-*.efi，倒计时 3 秒。回滚 profile 不会改变通配符的排序，下一次启动仍需核对选中代。
在保留 Fedora 期间由 Fedora 维护 systemd-boot 和密钥生命周期。更换证书前先验证新信任链、
保留可用旧入口，再安排迁移，不能直接用新密钥冒充旧代。

## 验证与未来接管

测试脚本接收 hook 使用的 settings JSON 和构建好的 toplevel，需 Python pefile、OpenSSL、
sbsigntool 及配置中的 ukify。在非特权临时目录运行，使用临时证书，错误 UUID 测试模拟设备查询。
正式验收还应在真实挂载上复核设备、签名、默认项及其他系统文件哈希，开机后用
`bootctl status`、`findmnt /`、`nvidia-smi` 和内核日志确认实际行为。

Fedora 退役前先保留其恢复介质、ESP/XBOOTLDR 备份及可启动旧项。另行评估支持现有分区布局的
Lanzaboote 或实现受管签名引导器，先在独立路径验签、实机试启动并演练回退，再明确移交更新职责。
在接管完成前不要删除旧引导器、修改默认项或启用 standard 模式。
