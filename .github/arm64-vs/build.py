#!/usr/bin/env python3
"""Install a VS .bin on KVM, then boot the published bytes with fresh UEFI variables."""
from contextlib import contextmanager
import hashlib
import http.server
import json
import os
from pathlib import Path
import re
import shutil
import socket
import subprocess
import sys
import tarfile
import threading

from pexpect import EOF, TIMEOUT
from pexpect.fdpexpect import fdspawn

FIRMWARE_SHA256, _ = Path(__file__).with_name('firmware.ref').read_text().split()
ONIE_SHA256 = 'ffcf0a59f2a8c78797534239f493c0bc85e2a7f12690c5db1ee676dab872cb4b'


def sha256(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def installer_version(path):
    marker = b'\nexit_marker\n'
    with path.open('rb') as f:
        f.seek(f.read(65536).index(marker) + len(marker))
        with tarfile.open(fileobj=f, mode='r:') as archive:
            script = archive.getmember('installer/install.sh')
            if not script.isfile() or script.size > 256 * 1024:
                raise ValueError('Invalid installer script')
            with archive.extractfile(script) as src:
                version, = re.findall(rb'(?m)^image_version="([^"\r\n]+)"$', src.read())
    return version.decode()


@contextmanager
def boot(work, install=False):
    fw = work / 'firmware/usr/share/AAVMF'
    shutil.copyfile(fw / 'AAVMF_VARS.fd', work / 'vars.fd')
    disk = 'disk.raw,format=raw' if install else 'verify.img,format=qcow2'
    cmd = [
        'qemu-system-aarch64', '-machine', 'virt,gic-version=3', '-accel', 'kvm',
        '-cpu', 'host', '-smp', '4', '-m', '8192', '-display', 'none', '-serial', 'stdio',
        '-drive', 'if=pflash,format=raw,readonly=on,file=firmware/usr/share/AAVMF/AAVMF_CODE.no-secboot.fd',
        '-drive', 'if=pflash,format=raw,file=vars.fd',
        '-device', 'virtio-scsi-pci,id=scsi0', '-drive', f'if=none,id=hd0,file={disk}',
        '-device', 'scsi-hd,drive=hd0,bootindex=1', '-device', 'virtio-net-pci,netdev=m0',
    ]
    if install:
        cmd += ['-netdev', 'user,id=m0', '-monitor', 'unix:monitor,server=on,wait=off',
                '-drive', 'file=onie/onie.iso,format=raw,media=cdrom,if=none,id=cd0,readonly=on',
                '-device', 'scsi-cd,drive=cd0,bootindex=0']
    else:
        cmd += ['-netdev', 'user,id=m0,restrict=on', '-monitor', 'none']
    with subprocess.Popen(cmd, cwd=work, stdin=subprocess.PIPE, stdout=subprocess.PIPE) as vm:
        console = fdspawn(vm.stdout, searchwindowsize=8192)

        def expect(pattern, reply=None, timeout=300):
            try:
                console.expect(pattern, timeout=timeout)
            except (EOF, TIMEOUT):
                raise RuntimeError(f'Boot failed waiting for {pattern!r}') from None
            if reply is not None:
                vm.stdin.write(reply.encode() + b'\r')
                vm.stdin.flush()
            return console.match

        try:
            yield expect
        finally:
            vm.terminate()
            try:
                vm.wait(timeout=10)
            except subprocess.TimeoutExpired:
                vm.kill()


def install(work):
    class Installer(http.server.SimpleHTTPRequestHandler):
        def send_head(self):
            if self.path != '/sonic-vs.bin':
                return self.send_error(404)
            return super().send_head()

        def translate_path(self, path):
            return str(work / 'installer/sonic-vs.bin')

    with (work / 'disk.raw').open('xb') as disk:
        disk.truncate(16 * 1024**3)
    with boot(work, install=True) as expect, http.server.ThreadingHTTPServer(('127.0.0.1', 0), Installer) as server:
        expect(b'ONIE: Executing installer: file:///lib/onie/onie-updater')
        with socket.socket(socket.AF_UNIX) as monitor:
            monitor.settimeout(5)
            monitor.connect(str(work / 'monitor'))
            monitor.recv(4096)
            monitor.sendall(b'eject -f cd0\n')
            monitor.recv(4096)
        expect(rb'(?i)rebooting|reboot: Restarting', timeout=600)
        expect(b'Please press Enter to activate this console', '')
        expect(b'ONIE:/ #', 'onie-discovery-stop')
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            expect(b'ONIE:/ #', f'onie-nos-install http://10.0.2.2:{server.server_port}/sonic-vs.bin')
            expect(b'ONIE: NOS install successful', timeout=1800)
            expect(b'reboot: Restarting|GNU GRUB')
        finally:
            server.shutdown()


def make_portable(work, image):
    raw = work / 'disk.raw'
    table = json.loads(subprocess.check_output(['sfdisk', '--json', raw]))['partitiontable']
    esp, = [p for p in table['partitions'] if p['type'].lower() == 'c12a7328-f81f-11d2-ba4b-00a0c93ec93b']
    fat = f"{raw}@@{esp['start'] * table['sectorsize']}"
    if subprocess.run(['mdir', '-i', fat, '::/EFI/BOOT'], capture_output=True).returncode:
        subprocess.run(['mmd', '-i', fat, '::/EFI/BOOT'], check=True)
    for src, dst in [('SONiC-OS/grubaa64.efi', 'BOOTAA64.EFI'), ('debian/grub.cfg', 'grub.cfg')]:
        subprocess.run(['mcopy', '-i', fat, f'::/EFI/{src}', work / dst], check=True)
        subprocess.run(['mcopy', '-o', '-i', fat, work / dst, f'::/EFI/BOOT/{dst}'], check=True)
    subprocess.run(['qemu-img', 'convert', '-f', 'raw', '-O', 'qcow2', raw, work / 'disk.img'], check=True)
    raw.unlink()
    with image.open('xb') as out:
        subprocess.run(['gzip', '-1nc', work / 'disk.img'], stdout=out, check=True)
    (work / 'disk.img').unlink()


def verify(work, image, build_sha, password):
    with (work / 'verify.img').open('xb') as disk:
        subprocess.run(['gzip', '-dc', image], stdout=disk, check=True)
    subprocess.run(['qemu-img', 'check', '-f', 'qcow2', work / 'verify.img'], check=True)
    with boot(work) as expect:
        expect(b'login: ', 'admin', timeout=1200)
        expect(b'Password:', password, timeout=60)
        expect(rb'\$ ', "grep -E '^(build_version|commit_id):' /etc/sonic/sonic_version.yml")
        version = expect(rb"build_version: '([^'\r\n]+)'")[1].decode()
        commit = expect(rb"commit_id: '([0-9a-f]{7,40})'")[1].decode()
        if not build_sha.startswith(commit):
            raise RuntimeError(f'Booted {commit}, expected {build_sha}')
        expected = installer_version(work / 'installer/sonic-vs.bin')
        if version != expected:
            raise RuntimeError(f'Booted version {version!r}, expected {expected!r}')
        return version


def main(work, build_sha, source_sha):
    password = os.environ.pop('VS_PASSWORD')
    if not password or not all(re.fullmatch('[0-9a-f]{40}', sha) for sha in (build_sha, source_sha)):
        raise ValueError('Missing VS password or invalid Git revision')
    firmware = work / 'efi/efi.deb'
    if sha256(work / 'onie/onie.iso') != ONIE_SHA256 or sha256(firmware) != FIRMWARE_SHA256:
        raise ValueError('ONIE or firmware checksum mismatch')
    subprocess.run(['dpkg-deb', '-x', firmware, work / 'firmware'], check=True)
    install(work)
    image = work / 'sonic-vs-arm64.img.gz'
    make_portable(work, image)
    metadata = {
        'build_sha': build_sha, 'source_sha': source_sha,
        'bin_sha256': sha256(work / 'installer/sonic-vs.bin'), 'image_sha256': sha256(image),
        'firmware_version': subprocess.check_output(['dpkg-deb', '-f', firmware, 'Version'], text=True).strip(),
        'firmware_sha256': FIRMWARE_SHA256, 'onie_iso_sha256': ONIE_SHA256,
        'build_version': verify(work, image, build_sha, password),
    }
    product = work / 'product'
    product.mkdir()
    image.rename(product / image.name)
    firmware.rename(product / 'qemu-efi-aarch64.deb')
    (product / 'sonic-vs-arm64.json').write_text(json.dumps(metadata, indent=2) + '\n')


if __name__ == '__main__':
    main(Path(sys.argv[1]), sys.argv[2], sys.argv[3])
