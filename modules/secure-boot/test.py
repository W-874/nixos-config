"""Integration tests. Supply settings.json and a built NixOS toplevel."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest.mock import patch

import install


def fails(callback, error):
    try:
        callback()
    except error:
        return
    raise AssertionError('expected rejection')


def test(base, cfg, top):
    dest, pins, state = (base / name for name in ('images', 'pins', 'state'))
    for path in (dest, pins, state):
        path.mkdir()
    cfg.update(key=str(base / 'key'), cert=str(base / 'cert'), keep=3)
    install.run('openssl', 'req', '-new', '-x509', '-newkey', 'rsa:2048', '-quiet',
                '-nodes', '-subj', '/CN=Temporary UKI Test', '-days', '1',
                '-keyout', cfg['key'], '-out', cfg['cert'])
    def put(n, **overrides):
        install.deploy(cfg | overrides, top, n, dest, pins, state)

    def image(n):
        return dest / f"{cfg['prefix']}-{n}.efi"

    foreign = [image(9), dest / 'fedora.efi', dest / 'bootmgfw.efi']
    for path in foreign:
        path.write_bytes(b'foreign')
    fails(lambda: put(9), RuntimeError)
    fails(lambda: install.mountpoint(cfg | dict(mount=str(dest))), subprocess.CalledProcessError)
    with patch.object(install, 'run', side_effect=[b'/dev/null vfat /', b'BAD']), \
         patch.object(install.os, 'stat', wraps=install.os.stat) as stat:
        original = stat._mock_wraps
        def device(path, **kwargs):
            if path == '/dev/null':
                from types import SimpleNamespace
                return SimpleNamespace(st_rdev=dest.stat().st_dev)
            return original(path, **kwargs)
        stat.side_effect = device
        try:
            install.mountpoint(cfg | dict(mount=str(dest)))
        except RuntimeError as exc:
            assert 'wrong XBOOTLDR UUID' in str(exc)
        else:
            raise AssertionError('accepted wrong UUID')
    put(1)
    original_hash = install.digest(image(1))
    put(1)
    fails(lambda: put(2, reserveMiB=10**10), RuntimeError)
    fails(lambda: put(2, key=str(base / 'missing')), subprocess.CalledProcessError)
    assert not image(2).exists() and install.digest(image(1)) == original_hash
    for n in (2, 3, 4, 1):
        put(n)
    assert [n for n in range(1, 5) if image(n).exists()] == [1, 3, 4]
    assert all(p.read_bytes() == b'foreign' for p in foreign)
    assert sorted(p.name for p in pins.iterdir()) == sorted(image(n).name for n in (1, 3, 4))
    assert not list(dest.glob('.uki-*'))
    print('PASS isolation, mount, UUID, signing, repeat, space, cleanup, rollback, pins')


with tempfile.TemporaryDirectory() as tmp:
    test(Path(tmp), json.loads(Path(sys.argv[1]).read_text()), Path(sys.argv[2]))
