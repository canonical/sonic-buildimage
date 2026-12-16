# linux kernel package — prebuilt linux-sonic from the Launchpad PPA
# (canonical-kernel-team/bootstrap), fetched via SONIC_ONLINE_DEBS, not built
# from source. Ubuntu packaging: image depends on separate linux-modules, no
# linux-kbuild, build-script tree ships inside linux-headers.

KERNEL_VERSION = 7.0.0
KERNEL_ABISUFFIX = -1002
KERNEL_FEATURESET = sonic
KERNEL_PKGVERSION = 7.0.0-1002.2
# Note: KVERSION_SHORT is used by Arista
KVERSION_SHORT := $(KERNEL_VERSION)$(KERNEL_ABISUFFIX)-$(KERNEL_FEATURESET)
ifeq ($(CONFIGURED_ARCH), armhf)
# Override kernel version for ARMHF as it uses arm MP (multi-platform) for short version
KVERSION ?= $(KVERSION_SHORT)-armmp
else
# Ubuntu linux-sonic ABI string omits the arch (unlike Debian's -amd64), so KVERSION = KVERSION_SHORT
KVERSION ?= $(KVERSION_SHORT)
endif

export KVERSION_SHORT KVERSION KERNEL_VERSION KERNEL_ABISUFFIX KERNEL_FEATURESET KERNEL_PKGVERSION

# Launchpad PPA binary pool — use ppa.launchpadcontent.net directly; the +files
# URL redirects to launchpadlibrarian.net, which is unreachable from the build env.
KERNEL_PPA_URL = https://ppa.launchpadcontent.net/canonical-kernel-team/bootstrap/ubuntu/pool/main/l/linux-sonic
ifeq ($(CONFIGURED_ARCH), arm64)
KERNEL_PKGVERSION = 7.0.0-1002.2+cx204y1
KERNEL_PPA_URL = https://ppa.launchpadcontent.net/tor-networking-team/nos/ubuntu/pool/main/l/linux-sonic
endif

# common headers (MAIN_TARGET)
LINUX_HEADERS_COMMON = linux-sonic-headers-$(KERNEL_VERSION)$(KERNEL_ABISUFFIX)_$(KERNEL_PKGVERSION)_all.deb
$(LINUX_HEADERS_COMMON)_URL = $(KERNEL_PPA_URL)/$(LINUX_HEADERS_COMMON)

# arch-specific image + modules + headers (derived from common)
LINUX_IMAGE   = linux-image-$(KVERSION)_$(KERNEL_PKGVERSION)_$(CONFIGURED_ARCH).deb
LINUX_MODULES = linux-modules-$(KVERSION)_$(KERNEL_PKGVERSION)_$(CONFIGURED_ARCH).deb
LINUX_HEADERS = linux-headers-$(KVERSION)_$(KERNEL_PKGVERSION)_$(CONFIGURED_ARCH).deb

# Prerequisite deb list for slave.mk RFS/installer targets (prefixed with
# IMAGE_DISTRO_DEBS_PATH there). Ubuntu packaging splits linux-modules out of
# the image deb, so both must be fetched before build_debian.sh cp's them;
# headers/common are not consumed by that cp path.
LINUX_KERNEL = $(LINUX_IMAGE) $(LINUX_MODULES)

$(LINUX_IMAGE)_URL   = $(KERNEL_PPA_URL)/$(LINUX_IMAGE)
$(LINUX_MODULES)_URL = $(KERNEL_PPA_URL)/$(LINUX_MODULES)
$(LINUX_HEADERS)_URL = $(KERNEL_PPA_URL)/$(LINUX_HEADERS)

# Install order via _DEPENDS topological -install prerequisites (slave.mk:1004):
#   linux-modules  before  linux-image  (image Depends: linux-modules)
#   common headers before  arch headers (arch headers Depends: common)
$(LINUX_IMAGE)_DEPENDS += $(LINUX_MODULES)
$(LINUX_HEADERS)_DEPENDS += $(LINUX_HEADERS_COMMON)

KERNEL_DEBS = $(LINUX_HEADERS_COMMON) $(LINUX_IMAGE) $(LINUX_MODULES) $(LINUX_HEADERS)

# Stalled downloads time out and retry; skip the build hook, whose md5 pre-download has no timeout
$(foreach deb,$(KERNEL_DEBS),$(eval $(deb)_CURL_OPTIONS = --connect-timeout 30 --speed-limit 1024 --speed-time 60 --remove-on-error))
$(foreach deb,$(KERNEL_DEBS),$(eval $(deb)_SKIP_VERSION = y))

SONIC_ONLINE_DEBS += $(KERNEL_DEBS)
