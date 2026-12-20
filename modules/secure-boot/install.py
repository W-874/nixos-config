"""Install only UKIs belonging to the active NixOS system profile."""
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tempfile

import pefile


def check(ok, reason):
    if not ok:
        raise RuntimeError(reason)


def run(*args):
    return subprocess.check_output(args)


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def sync(path):
    fd = os.open(path, os.O_RDONLY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def mountpoint(cfg):
    boot = Path(cfg['mount'])
    check(boot.is_absolute() and boot.resolve() == boot, 'unsafe mount path')
    dev, fs, root = run('findmnt', '-rnM', boot, '-o', 'SOURCE,FSTYPE,FSROOT').decode().split()
    check(fs == 'vfat' and root == '/', 'not a whole FAT filesystem')
    check(os.stat(dev).st_rdev == boot.stat().st_dev, 'device mismatch')
    for name, value in [('UUID', cfg['uuid']), ('PARTUUID', cfg['partuuid'])]:
        check(run('blkid', '-s', name, '-o', 'value', dev).decode().strip() == value,
              'wrong XBOOTLDR ' + name)
    for path in (boot / 'EFI', boot / 'EFI/Linux'):
        path.mkdir(exist_ok=True)
        check(path.stat().st_dev == boot.stat().st_dev and not path.is_mount(),
              'nested mount under XBOOTLDR')
    return boot / 'EFI/Linux'


def trusted(der):
    variables = Path('/sys/firmware/efi/efivars')
    guid = '8be4df61-93ca-11d2-aa0d-00e098032b8c'
    for var, expected in [('SecureBoot', 1), ('SetupMode', 0)]:
        check((variables / f'{var}-{guid}').read_bytes()[4:] == bytes([expected]), var)
    db = (variables / 'db-d719b2cb-3d3a-4596-a3bc-dad00e67656f').read_bytes()[4:]
    while db:
        size, header, stride = struct.unpack_from('<III', db, 16)
        check(28 + header <= size <= len(db) and stride > 16, 'invalid EFI signature list')
        # EFI_CERT_X509_GUID in EFI byte order, with a 16-byte owner per entry.
        if db[:16] == bytes.fromhex('a159c0a5e494a74a87b5ab155c2bf072'):
            if any(db[i + 16:i + stride] == der for i in range(28 + header, size, stride)):
                return
        db = db[size:]
    raise RuntimeError('certificate not enrolled in db')


def credentials(cfg):
    for field in ('key', 'cert'):
        path = Path(cfg[field])
        check(path.is_absolute() and path.resolve() == path and path.is_file()
              and not path.is_relative_to('/nix/store'), 'unsafe credential path')
        for parent in path.parents:
            check(parent.stat().st_uid == 0 and not parent.stat().st_mode & 0o022,
                  'unsafe credential directory')
        check(path.stat().st_uid == 0 and not path.stat().st_mode & 0o077,
              'unsafe credential permissions')
    cert = cfg['cert']
    der = run('openssl', 'x509', '-in', cert, '-outform', 'DER')
    check(hashlib.sha256(der).hexdigest() == cfg['fingerprint'].lower(), 'unexpected db cert')
    trusted(der)
    run('openssl', 'x509', '-in', cert, '-checkend', '0', '-noout')
    check(run('openssl', 'pkey', '-in', cfg['key'], '-pubout') ==
          run('openssl', 'x509', '-in', cert, '-pubkey', '-noout'), 'key mismatch')


def inputs(top, cfg):
    spec = json.loads((top / 'boot.json').read_text())
    b = spec['org.nixos.bootspec.v1']
    check(b['toplevel'] == str(top) and b['init'] == str(top / 'init')
          and os.access(b['init'], os.X_OK), 'wrong init')
    check(not b.get('initrdSecrets') and not spec.get('org.nixos.extra-initrd.v1', {}).get('paths'),
          'extra initrds and secrets unsupported')
    params = b['kernelParams']
    check([p for p in params if p.startswith(('root=', 'init='))] == ['root=fstab'],
          'unexpected root or init override')
    rows = [line.split() for line in (top / 'etc/fstab').read_text().splitlines()]
    check([r[0] for r in rows if len(r) >= 4 and r[1] == '/'] == [cfg['root']], 'wrong fstab root')
    if cfg.get('rootSubvolume'):
        check(any(len(r) >= 4 and r[1:3] == ['/', 'btrfs'] and
                  'subvol=' + cfg['rootSubvolume'] in r[3].split(',') for r in rows),
              'wrong Btrfs root subvolume')
    return b, ' '.join(['init=' + b['init'], *params])


def verify(path, cfg, b, cmd, generation):
    run('sbverify', '--cert', cfg['cert'], path)
    with pefile.PE(str(path), fast_load=True) as pe:
        sections = {s.Name.rstrip(b'\0'): s for s in pe.sections}
        def data(name):
            s = sections[name]
            return s.get_data(length=s.Misc_VirtualSize)
        for name in ('linux', 'initrd'):
            source = b['kernel' if name == 'linux' else name]
            check(data(('.' + name).encode()) == Path(source).read_bytes(), name + ' mismatch')
        check(data(b'.cmdline').rstrip(b'\0').decode() == cmd, 'wrong cmdline')
        release = data(b'.osrel').rstrip(b'\0').decode().splitlines()
        check(f'VERSION_ID={generation}' in release and 'SORT_KEY=zz-' + cfg['prefix'] in release,
              'wrong version or sort key')
        check(data(b'.uname').rstrip(b'\0'), 'missing kernel version')


def deploy(cfg, top, generation, dest, roots, state):
    b, cmd = inputs(top, cfg)
    prefix = cfg['prefix']
    name = f'{prefix}-{generation}.efi'
    final = dest / name
    pin = roots / name
    record = state / name
    if final.exists():
        check(record.is_file() and record.read_text() == digest(final)
              and pin.is_symlink() and pin.resolve() == top, 'unowned or modified UKI')
        verify(final, cfg, b, cmd, generation)
    else:
        check(not pin.is_symlink() or pin.resolve() == top, 'generation number reused')
        with tempfile.TemporaryDirectory(dir=state) as tmp:
            image = Path(tmp) / 'image'
            release = Path(tmp) / 'os-release'
            release.write_text(f'ID=nixos\nNAME=NixOS\nPRETTY_NAME="NixOS {prefix} generation {generation}"\n'
                               f'VERSION_ID={generation}\nSORT_KEY=zz-{prefix}\n')
            run(cfg['ukify'], 'build', '--config=/dev/null', '--stub', cfg['stub'],
                '--linux', b['kernel'], '--initrd', b['initrd'], '--cmdline', cmd,
                '--os-release', '@' + str(release), '--output', image)
            reserve = cfg['reserveMiB'] * 1024**2
            check(shutil.disk_usage(dest).free >= reserve + image.stat().st_size + 1024**2,
                  'insufficient XBOOTLDR space')
            with tempfile.NamedTemporaryFile(dir=dest, prefix='.uki-', delete=False) as f:
                stage = Path(f.name)
            try:
                run('sbsign', '--key', cfg['key'], '--cert', cfg['cert'], '--output', stage, image)
                sync(stage)
                verify(stage, cfg, b, cmd, generation)
                check(shutil.disk_usage(dest).free >= reserve, 'reserve exceeded')
                if not pin.is_symlink():
                    pin.symlink_to(top)
                sync(roots)
                record.write_text(digest(stage))
                sync(record)
                sync(state)
                check(not final.exists(), 'destination changed')
                stage.rename(final)
                sync(dest)
            finally:
                stage.unlink(missing_ok=True)

    # Only prune files with a private receipt, an exact digest and an associated GC root.
    history = []
    for receipt in state.iterdir():
        match = re.fullmatch(re.escape(prefix) + r'-([1-9][0-9]*)\.efi', receipt.name)
        if match and receipt != record:
            history.append((int(match[1]), receipt))
    for _, receipt in sorted(history, reverse=True)[cfg['keep'] - 1:]:
        old, link = dest / receipt.name, roots / receipt.name
        if link.is_symlink() and old.is_file() and digest(old) == receipt.read_text():
            old.unlink()
            sync(dest)
            link.unlink()
            receipt.unlink()
    print(final, digest(final))


def main(cfg, target):
    os.umask(0o077)
    state = Path('/var/lib/nixos-uki') / cfg['prefix']
    roots = Path('/nix/var/nix/gcroots/nixos-uki') / cfg['prefix']
    for path in (state, roots):
        path.mkdir(parents=True, exist_ok=True)
    with (state / 'lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        profile = Path('/nix/var/nix/profiles/system')
        top = Path(target).resolve(strict=True)
        match = re.fullmatch(r'system-([1-9][0-9]*)-link', profile.readlink().name)
        check(match and profile.resolve() == top and top.parent == Path('/nix/store'),
              'hook target must match the active numbered profile')
        run('nix-store', '-qR', top)
        credentials(cfg)
        deploy(cfg, top, int(match[1]), mountpoint(cfg), roots, state)


if __name__ == '__main__':
    main(json.loads(Path(sys.argv[1]).read_text()), sys.argv[2])
