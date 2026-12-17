# 在 X280 配置 YubiKey，跨机器使用 GPG 和 SSH

X280、X230 和 work-vm 共用 [YubiKey 模块](../modules/yubikey.nix)。系统用 `pcscd` 访问读卡器，由 `gpg-agent` 同时处理 GPG 和 SSH，Qt Pinentry 负责询问口令。SSH 服务端默认关闭。需要远程登录时，先在主机配置中启用 `services.openssh.enable` 并配置授权公钥，保留本地控制台，验证新会话可登录后再切换。虚拟机还需把 USB 设备连接到来宾系统。

**只在一台可信机器上写卡一次。** 以后每台机器都只需要更新后的 OpenPGP 公钥和这把 YubiKey。以下用 Fish，假设你已有 GPG 主密钥，希望保留普通 OpenSSH Ed25519 私钥对应的 SSH 公钥。若主密钥在离线机上，在离线机完成第 2 至 5 节，X280 只执行第 1、6 节。

## 1. 在 X280 应用配置

在本机终端操作，保留已有 SSH 会话或备用登录方式。确认工作区干净、当前分支为 `codex/x280-fresh-install`，再拉取和构建。

```fish
cd ~/nixos-config
git status -sb
git pull --ff-only && nixos-rebuild build --flake .#thinkpad-x280
```

构建成功后执行 `sudo nixos-rebuild test --flake .#thinkpad-x280`。检查下面两个命令，三个 socket 都应为 `active`。若旧会话尚未加载用户单元，先完全注销再登录并复查。确认 SSH 和桌面正常后执行 `sudo nixos-rebuild switch --flake .#thinkpad-x280`，完全注销并重新登录，让新会话使用正确的代理。

```fish
systemctl is-active pcscd.socket
systemctl --user is-active gpg-agent.socket gpg-agent-ssh.socket
```

插入一把 YubiKey，在本机普通用户终端运行。前两行应输出同一个路径，末尾是 `S.gpg-agent.ssh`。

```fish
echo $SSH_AUTH_SOCK
gpgconf --list-dirs agent-ssh-socket
ykman info
ykman openpgp info
gpg --card-status
```

- 确认 USB 的 OpenPGP 应用已启用。仅支持 FIDO 的 Security Key 无法执行此流程。YubiKey 5 的 Ed25519 和 Curve25519 示例需要支持这些算法的固件和型号，通常为 5.2.3 及以上。先核对 [Yubico 算法表](https://docs.yubico.com/hardware/yubikey/yk-tech-manual/yk5-apps-openpgp.html)。
- 核对序列号和 Signature、Encryption、Authentication 三个槽。每槽只能存一把密钥。**目标槽已有指纹就停下，别覆盖、别 reset。** 若卡已配置好且指纹正确，直接到第 6 节。
- 只有仍使用出厂 PIN 的新卡才需先改 OpenPGP 用户 PIN 和管理 PIN。依次运行 `gpgconf --kill scdaemon`、`ykman openpgp access change-pin`、`ykman openpgp access change-admin-pin`，按交互提示输入并分别妥善保存。不要猜 PIN 或把它写进命令行。参见 [ykman 的 OpenPGP 命令](https://docs.yubico.com/software/yubikey/tools/ykman/OpenPGP_Commands.html)。

## 2. 准备离线备份和独立的写卡环境

先用 `gpg -K --with-subkey-fingerprint` 找到主密钥完整指纹。以下路径均为示例。把 `B` 改成**已经挂载的加密离线介质上的新目录**，确认挂载后再操作。保留原始 SSH 私钥、已有撤销证书和恢复途径。备份文件不得进入 Git、Nix 配置或云同步目录。

如果原密钥就在当前机器，先导出。已有可用的离线备份时，直接使用它，跳过导出。

```fish
set -gx B /run/media/walker874/ENCRYPTED/yubikey-backup
set -gx FPR '替换为主密钥完整指纹'
umask 077
mkdir -m 700 "$B"
gpg --output "$B/original.gpg" --export-secret-keys "$FPR"
```

在新开的 Fish 子进程内用临时密钥环操作，避免改动日常密钥环。确认 `$XDG_RUNTIME_DIR` 是本机用户私有的运行时目录。每条命令成功后再继续。

```fish
gpgconf --kill scdaemon
set -gx WORK (mktemp -d "$XDG_RUNTIME_DIR/yubikey.XXXXXXXX")
test -d "$WORK" && echo enable-ssh-support > "$WORK/gpg-agent.conf" && env GNUPGHOME="$WORK" fish
```

确认 `echo $GNUPGHOME` 与 `echo $WORK` 指向相同的新目录，再在这个子进程里继续。这里的 `enable-ssh-support` 只用于临时的独立代理。

```fish
gpgconf --launch gpg-agent
set -gx SSH_AUTH_SOCK (gpgconf --list-dirs agent-ssh-socket)
gpg --import "$B/original.gpg"
gpg -K --with-subkey-fingerprint "$FPR"
```

核对主密钥和所需子密钥指纹及有效期。`sec#`、`ssb#` 表示私钥不可用，`>` 表示卡上密钥。需要新增子密钥时必须能使用有认证能力的主密钥。只有公钥或卡存根无法完成私钥迁移。

## 3. 准备签名、解密和 SSH 认证子密钥

已有合适的 `[S]` 和 `[E]` 子密钥就沿用。若只有 `[SC]` 主密钥用于签名，建议新增签名子密钥，主密钥保留离线。以下两行按需单独执行，有效期示例为两年。新增解密密钥不能解开用旧密钥加密的历史数据。

```fish
gpg --quick-add-key "$FPR" ed25519 sign 2y
gpg --quick-add-key "$FPR" cv25519 encr 2y
```

SSH 认证槽从下面三种方式中选一种。

### 沿用原来的 SSH 公钥

适用于有原始私钥文件且卡支持其算法的普通 SSH 密钥。以 Ed25519 为例，替换为实际路径。硬件绑定的 `sk-...` 密钥不能这样迁移。将 SSH 公钥绑定到 OpenPGP 身份后，分享完整的 OpenPGP 公钥会同时公开这层关联。

```fish
set OLD /替换为原私钥路径/id_ed25519
ssh-keygen -lf "$OLD.pub"
ssh-add "$OLD"
gpg-connect-agent 'KEYINFO --ssh-list --ssh-fpr=sha256' /bye
```

确认 `SHA256:...` 与第一条命令一致，记下匹配行中 `KEYINFO` 后紧跟的 40 位十六进制 **keygrip**。此时 [ssh-add 只把私钥交给临时 gpg-agent](https://www.gnupg.org/documentation/manuals/gnupg/Agent-Options.html)，可能先问原 SSH 口令，再问保护新副本的口令。还没有写卡。

运行 `gpg --expert --edit-key "$FPR"`，在 `gpg>` 下进行以下操作。

1. 输入 `addkey`，选择 `Existing key`（GnuPG 2.4.9 的选项 13），粘贴 keygrip。
2. 按菜单切换用途，只保留 `Authenticate`。例如当前只有 Sign 时依次输入 `S`、`A`、`Q`，以实际显示为准。
3. 设置有效期，确认并输入 `save`。这一步把原 SSH 公钥绑定为 `[A]` 子密钥。

### 已有合适的 GPG 认证子密钥

直接用它，跳过 `ssh-add` 和 `addkey`。检查下一节导出的 SSH 指纹是否已在服务器登记。

### 新建 SSH 身份

如果希望与原 SSH 身份分开，执行 `gpg --quick-add-key "$FPR" ed25519 auth 2y`。在停用旧登录方式前，先把下一节的 SSH 公钥加入 GitHub 或服务器的 `authorized_keys` 并验证登录。

## 4. 写卡前核对公钥，验证备份能恢复

```fish
gpg -K --with-subkey-fingerprint "$FPR"
set AUTH '替换为目标 A 子密钥完整指纹'
gpg --output "$B/public.asc" --armor --export "$FPR"
gpg --export-ssh-key "$AUTH!" > "$B/yubikey.pub"
ssh-keygen -lf "$B/yubikey.pub"
gpg --output "$B/before-card.gpg" --export-secret-keys "$FPR"
```

沿用旧 SSH 身份时，这里的 SHA256 指纹必须和原 `.pub` 一致，若不同就不要继续。完整恢复测试在另一个临时目录中运行。

```fish
set CHECK (mktemp -d "$XDG_RUNTIME_DIR/yubikey-check.XXXXXXXX")
env GNUPGHOME="$CHECK" gpg --import "$B/before-card.gpg"
env GNUPGHOME="$CHECK" gpg -K --with-subkey-fingerprint "$FPR"
env GNUPGHOME="$CHECK" gpgconf --kill all
```

确认所有要写入的私钥均成功恢复、指纹一致且无 `#` 或 `>` 标记。用 `echo $CHECK` 记下恢复测试目录，稍后清理。将 **public.asc 和 yubikey.pub 两个公开文件**另存到日常使用的位置，例如 `~/yubikey-public/`。保留加密离线备份。只把公开文件带到其他机器。

## 5. 把选定子密钥分别写入卡槽

再次运行 `gpg --card-status` 核对序列号和空槽，然后运行 `gpg --edit-key "$FPR"`。每次只选一个子密钥，按实际列表从 1 开始计数。

| 子密钥用途 | 目标槽 |
| --- | --- |
| `[S]` 签名 | 1 · Signature |
| `[E]` 解密 | 2 · Encryption |
| `[A]` SSH | 3 · Authentication |

每次先输入 `key 0` 清空选择，再输入 `key N`，把 N 换成实际序号。检查只有目标子密钥旁有 `*`，再输入 `keytocard`，选择表中的槽，按提示输入口令和管理 PIN。可用槽以菜单为准。重复到所需子密钥都已写入，最后输入 `save`。

**出现移动主密钥或覆盖已有密钥的提示时回答 no 并停下。** [GnuPG 的 keytocard](https://www.gnupg.org/documentation/manuals/gnupg/OpenPGP-Key-Management.html) 会当场写卡，退出不保存也不能回滚硬件写入。`save` 后当前密钥环里的相应私钥变成卡存根，无法从卡中取回原私钥。

用 `gpg --card-status` 逐个核对卡槽指纹。然后运行 `gpgconf --kill all`、`exit` 退出临时 Fish。确认已经回到日常环境后，清理本次创建的两个临时密钥环目录（`yubikey.*` 和 `yubikey-check.*`），不要删除日常密钥环或备份。卸载加密介质。

## 6. 在 X280 和其他机器使用

先在每台机器应用其对应的 Flake 目标（`thinkpad-x280`、`thinkpad-x230`、`work-vm`）。在普通用户的日常会话里，把下方路径换成两个公开文件的实际位置。插卡后先核对第一条命令列出的指纹，再导入公钥。

```fish
gpg --show-keys --with-subkey-fingerprint ~/yubikey-public/public.asc
gpg --import ~/yubikey-public/public.asc
gpg --card-status
gpg -K --with-subkey-fingerprint
ssh-add -l
ssh-add -T ~/yubikey-public/yubikey.pub
```

卡上子密钥应显示为 `ssb>`。如果当前机器已有同一份私钥，导入公钥不会把它变成卡存根。先在只有公钥的另一台机器验证。用下面的命令验证指定签名子密钥和 GitHub SSH 登录。GitHub 测试需要已登记对应 SSH 公钥，首次连接需核对主机指纹。已有身份且公钥指纹一致时无需重新登记。

```fish
set SIGN '替换为 S 子密钥完整指纹'
echo yubikey-test | gpg --local-user "$SIGN!" --clearsign | gpg --verify
ssh -o IdentitiesOnly=yes -i ~/yubikey-public/yubikey.pub -T git@github.com
```

拔卡后重试 `ssh-add -T` 和签名，应失败或要求插卡。仍然成功时检查本机是否有相同私钥或使用了其他代理。写卡不会删除现有的 `~/.ssh/id_ed25519` 或其他密钥环里的原件。保留恢复途径，验证完成前不要删除旧密钥。

若读卡器被占用，关闭其他读卡应用，运行 `gpgconf --kill scdaemon` 再试 `ykman openpgp info` 和 `gpg --card-status`。若 SSH 找不到卡，先核对第 1 节两个 socket 路径，确保没有沿用旧会话或 SSH 转发的代理。更多说明见 [Yubico 的 OpenPGP SSH 指南](https://developers.yubico.com/PGP/SSH_authentication/)。
