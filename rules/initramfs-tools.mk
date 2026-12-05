# initramfs-tools package
#
# resolute: not built. The image installs Ubuntu's initramfs-tools from the archive
# (see build_debian.sh). Kept for reference; the definitions below are not registered
# in SONIC_MAKE_DEBS, so no target is generated for them.

INITRAMFS_TOOLS_VERSION = 0.142
export INITRAMFS_TOOLS_VERSION

INITRAMFS_TOOLS = initramfs-tools_$(INITRAMFS_TOOLS_VERSION)_all.deb
$(INITRAMFS_TOOLS)_SRC_PATH = $(SRC_PATH)/initramfs-tools
# SONIC_MAKE_DEBS += $(INITRAMFS_TOOLS)

INITRAMFS_TOOLS_CORE = initramfs-tools-core_$(INITRAMFS_TOOLS_VERSION)_all.deb
# $(eval $(call add_extra_package,$(INITRAMFS_TOOLS),$(INITRAMFS_TOOLS_CORE)))
