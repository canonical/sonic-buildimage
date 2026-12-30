import hashlib
import json
import subprocess
import sys
import zipfile
from pathlib import Path

import pytest

UNPACK = Path(__file__).resolve().parents[1] / 'machine/unpack.py'
FIRMWARE = 'qemu-efi-aarch64.deb'


@pytest.mark.parametrize('case', ['valid', 'missing', 'duplicate', 'corrupt', 'untrusted', 'oversized'])
def test_arm64_firmware(tmp_path, case):
    sha = 'a' * 40
    pin = hashlib.sha256(b'firmware').hexdigest()
    (tmp_path / 'firmware.ref').write_text(f'{pin}  https://example.invalid/efi.deb\n')
    config = tmp_path / 'target.json'
    config.write_text(json.dumps({'arch': 'arm64', 'sha': sha, 'event': 'push'}))
    deb = b'changed' if case in ('corrupt', 'untrusted') else b'firmware'
    if case == 'oversized':
        deb = bytes(8 * 1024**2 + 1)
    meta = {'source_sha': sha, 'build_sha': sha, 'image_sha256': hashlib.sha256(b'disk').hexdigest(),
            'firmware_sha256': hashlib.sha256(deb).hexdigest() if case == 'untrusted' else pin}
    archive = tmp_path / 'image.zip'
    with zipfile.ZipFile(archive, 'x', zipfile.ZIP_DEFLATED) as z:
        z.writestr('sonic-vs-arm64.img.gz', b'disk')
        z.writestr('sonic-vs-arm64.json', json.dumps(meta))
        if case != 'missing':
            z.writestr(FIRMWARE, deb)
        if case == 'duplicate':
            with pytest.warns(UserWarning, match='Duplicate name'):
                z.writestr(FIRMWARE, deb)
    disk = tmp_path / 'sonic-vs.img.gz'
    result = subprocess.run([sys.executable, '-I', UNPACK, archive, disk, config], capture_output=True, text=True)
    if case == 'valid':
        assert result.returncode == 0, result.stderr
        assert result.stdout.strip() == meta['image_sha256']
        assert disk.read_bytes() == b'disk'
        assert (tmp_path / FIRMWARE).read_bytes() == deb
    else:
        assert result.returncode != 0
        expected = {'untrusted': 'unexpected AAVMF version', 'corrupt': 'arm64 firmware checksum mismatch'}
        assert expected.get(case, 'invalid arm64 firmware artifact') in result.stderr
        assert not disk.exists() and not (tmp_path / FIRMWARE).exists()
