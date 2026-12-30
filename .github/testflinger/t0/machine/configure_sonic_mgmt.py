#!/usr/bin/env python3
"""Apply the KVM testbed settings of the upstream guide to a sonic-mgmt tree.

usage: configure_sonic_mgmt.py <sonic-mgmt dir> <vm host user> <vm host password> [arch]
"""
import re
import sys
from pathlib import Path

PY = "ansible_python_interpreter: /usr/bin/python3"


def set_creds(text, user, password):
    return set_vars(text, vm_host_user=user, vm_host_password=password, vm_host_become_password=password)


def set_vars(text, **updates):
    for key, value in updates.items():
        text, count = re.subn(r"(?m)^%s:.*$" % key, "%s: %s" % (key, value), text)
        if count != 1:
            raise ValueError("expected one %s line, found %d" % (key, count))
    return text


def set_inventory(text, user):
    text = re.sub(r"(?m)^([ \t]+)ansible_user: admin\n(?!\1%s)" % re.escape(PY),
                  lambda m: "%sansible_user: admin\n%s%s\n" % (m.group(1), m.group(1), PY), text)
    return re.sub(r"(?m)^([ \t]+)(ansible_user|vm_host_user): use_own_value$",
                  lambda m: "%s%s: %s" % (m.group(1), m.group(2), user), text)


def set_server(text):
    return text if PY in text else text.rstrip("\n") + "\n\n" + PY + "\n"


def main(root, user, password, arch="amd64"):
    ansible = Path(root) / "ansible"
    for creds in (ansible / "group_vars/all/creds.yml", ansible / "group_vars/vm_host/creds.yml"):
        creds.write_text(set_creds(creds.read_text(), user, password))
    inventory = ansible / "veos_vtb"
    inventory.write_text(set_inventory(inventory.read_text(), user))
    server = ansible / "host_vars/STR-ACS-VSERV-01.yml"
    server.write_text(set_server(server.read_text()))
    if arch == "arm64":
        server.write_text(server.read_text() + "vm_seclabel: false\n"
                          "vm_aarch64_uefi_code: /opt/aavmf/usr/share/AAVMF/AAVMF_CODE.no-secboot.fd\n"
                          "vm_aarch64_uefi_vars: /opt/aavmf/usr/share/AAVMF/AAVMF_VARS.fd\n")
        ceos = ansible / "group_vars/vm_host/ceos.yml"
        ceos.write_text(set_vars(ceos.read_text(), ceos_image_filename="cEOSarm-lab-4.34.9.2M.tar",
                                 ceos_image_orig="ceosimage:4.34.9.2M", ceos_image="ceosimage:4.34.9.2M-1"))
    (ansible / "password.txt").write_text("abc\n")


if __name__ == "__main__":
    main(*sys.argv[1:])
