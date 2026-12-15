#!/usr/bin/env python3
"""Apply the KVM testbed settings of the upstream guide to a sonic-mgmt tree.

usage: configure_sonic_mgmt.py <sonic-mgmt dir> <vm host user> <vm host password> [--arch amd64|arm64] [--ceos-ver VER]
"""
import argparse
import re
from pathlib import Path

PY = "ansible_python_interpreter: /usr/bin/python3"
ARM64_SERVER_LINES = (
    "vm_seclabel: false",
    "vm_aarch64_uefi_code: /opt/aavmf/usr/share/AAVMF/AAVMF_CODE.no-secboot.fd",
    "vm_aarch64_uefi_vars: /opt/aavmf/usr/share/AAVMF/AAVMF_VARS.fd",
    "ptf_modified: true",
)


def set_creds(text, user, password):
    for key, value in (("vm_host_user", user), ("vm_host_password", password), ("vm_host_become_password", password)):
        text, count = re.subn(r"(?m)^%s:.*$" % key, "%s: %s" % (key, value), text)
        if count != 1:
            raise ValueError("expected one %s line, found %d" % (key, count))
    return text


def set_inventory(text, user):
    text = re.sub(r"(?m)^([ \t]+)ansible_user: admin\n(?!\1%s)" % re.escape(PY),
                  lambda m: "%sansible_user: admin\n%s%s\n" % (m.group(1), m.group(1), PY), text)
    return re.sub(r"(?m)^([ \t]+)(ansible_user|vm_host_user): use_own_value$",
                  lambda m: "%s%s: %s" % (m.group(1), m.group(2), user), text)


def set_server(text, arch="amd64"):
    if PY not in text:
        text = text.rstrip("\n") + "\n\n" + PY + "\n"
    if arch == "arm64":
        missing = [line for line in ARM64_SERVER_LINES if line not in text]
        if missing:
            text = text.rstrip("\n") + "\n" + "\n".join(missing) + "\n"
    return text


def set_ceos(text, ceos_ver):
    updates = (
        ("ceos_image_filename", "cEOSarm-lab-%s.tar" % ceos_ver),
        ("ceos_image_orig", "ceosimage:%s" % ceos_ver),
        ("ceos_image", "ceosimage:%s-1" % ceos_ver),
    )
    for key, value in updates:
        text, count = re.subn(r"(?m)^%s:.*$" % key, "%s: %s" % (key, value), text)
        if count != 1:
            raise ValueError("expected one %s line, found %d" % (key, count))
    return text


def main(root, user, password, arch="amd64", ceos_ver="4.34.9.2M"):
    ansible = Path(root) / "ansible"
    for creds in (ansible / "group_vars/all/creds.yml", ansible / "group_vars/vm_host/creds.yml"):
        creds.write_text(set_creds(creds.read_text(), user, password))
    inventory = ansible / "veos_vtb"
    inventory.write_text(set_inventory(inventory.read_text(), user))
    server = ansible / "host_vars/STR-ACS-VSERV-01.yml"
    server.write_text(set_server(server.read_text(), arch=arch))
    if arch == "arm64":
        ceos = ansible / "group_vars/vm_host/ceos.yml"
        ceos.write_text(set_ceos(ceos.read_text(), ceos_ver))
    (ansible / "password.txt").write_text("abc\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root")
    parser.add_argument("user")
    parser.add_argument("password")
    parser.add_argument("--arch", choices=("amd64", "arm64"), default="amd64")
    parser.add_argument("--ceos-ver", default="4.34.9.2M")
    a = parser.parse_args()
    main(a.root, a.user, a.password, arch=a.arch, ceos_ver=a.ceos_ver)
