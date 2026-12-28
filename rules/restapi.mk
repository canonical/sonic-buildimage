# sonic-rest-api package

RESTAPI = sonic-rest-api_1.0.1_$(CONFIGURED_ARCH).deb
$(RESTAPI)_SRC_PATH = $(SRC_PATH)/sonic-restapi

$(RESTAPI)_DEPENDS += $(LIBSWSSCOMMON_DEV) $(LIBSWSSCOMMON)
$(RESTAPI)_RDEPENDS += $(LIBSWSSCOMMON)
SONIC_DPKG_DEBS += $(RESTAPI)

RESTAPI_DBG = sonic-rest-api-dbgsym_1.0.1_$(CONFIGURED_ARCH).deb
$(eval $(call add_derived_package,$(RESTAPI),$(RESTAPI_DBG)))
