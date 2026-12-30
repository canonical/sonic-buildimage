#!/usr/bin/env python3
"""Extract the expected disk and, on arm64, its pinned boot firmware."""
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path


archive, output, config = sys.argv[1:]
target = json.loads(Path(config).read_text())
name = {'amd64': 'sonic-vs.img.gz', 'arm64': 'sonic-vs-arm64.img.gz'}[target['arch']]
with zipfile.ZipFile(archive) as z:
    if z.namelist().count(name) != 1:
        raise ValueError('expected exactly one ' + name)
    if target['arch'] == 'arm64':
        info = 'sonic-vs-arm64.json'
        if z.namelist().count(info) != 1 or z.getinfo(info).file_size > 65536:
            raise ValueError('invalid arm64 metadata')
        meta = json.loads(z.read(info))
        if not re.fullmatch('[0-9a-f]{40}', meta['build_sha']) or meta['source_sha'] != target['sha']:
            raise ValueError('wrong arm64 disk revision')
        if target['event'] != 'pull_request' and meta['build_sha'] != target['sha']:
            raise ValueError('unexpected arm64 build SHA')
        expected, _ = Path(config).with_name('firmware.ref').read_text().split()
        if meta['firmware_sha256'] != expected:
            raise ValueError('unexpected AAVMF version')
        firmware = 'qemu-efi-aarch64.deb'
        if z.namelist().count(firmware) != 1 or z.getinfo(firmware).file_size > 8 * 1024**2:
            raise ValueError('invalid arm64 firmware artifact')
        deb = z.read(firmware)
        if hashlib.sha256(deb).hexdigest() != expected:
            raise ValueError('arm64 firmware checksum mismatch')
        with Path(output).with_name(firmware).open('xb') as dest:
            dest.write(deb)
    digest = hashlib.sha256()
    with z.open(name) as src, open(output, 'xb') as dest:
        for block in iter(lambda: src.read(1024 * 1024), b''):
            digest.update(block)
            dest.write(block)
    if target['arch'] == 'arm64' and digest.hexdigest() != meta['image_sha256']:
        raise ValueError('arm64 disk checksum mismatch')
    print(digest.hexdigest())
