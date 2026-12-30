#!/usr/bin/env python3
"""Stream just the expected disk from a verified build artifact."""
import hashlib
import json
import os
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
        if meta['firmware_sha256'] != os.environ['FIRMWARE_SHA256']:
            raise ValueError('unexpected AAVMF version')
    digest = hashlib.sha256()
    with z.open(name) as src, open(output, 'xb') as dest:
        for block in iter(lambda: src.read(1024 * 1024), b''):
            digest.update(block)
            dest.write(block)
    if target['arch'] == 'arm64' and digest.hexdigest() != meta['image_sha256']:
        raise ValueError('arm64 disk checksum mismatch')
    print(digest.hexdigest())
