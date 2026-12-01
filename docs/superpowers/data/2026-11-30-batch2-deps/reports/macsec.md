# Real dependencies: traces/vs/macsec/rootfs-pruned.tar

| package | evidence (count, sample) | platforms | covering slices |
|---|---|---|---|
| base-files | 1: trace /etc/host.conf | broadcom,vs | base-files_release-info |
| bash | 1: trace /usr/bin/bash | broadcom,vs | bash_bins |
| coreutils-from-uutils | 9: trace /usr/bin/cat; trace /usr/bin/chmod; trace /usr/bin/cp | broadcom,vs | NO-SDF |
| gnu-coreutils | 2: trace /usr/bin/gnucp; trace /usr/bin/gnurm | broadcom,vs | gnu-coreutils_cp-bin gnu-coreutils_rm-bin |
| grep | 1: trace /usr/bin/grep | broadcom,vs | grep_bins |
| libacl1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1.1.2302 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libacl.so.1 | broadcom,static,vs | libacl1_libs |
| libattr1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1.1.2502 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libattr.so.1 | broadcom,static,vs | libattr1_libs |
| libblkid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1.1.0 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; trace /usr/lib/x86_64-linux-gnu/libblkid.so.1 | broadcom,static,vs | libblkid1_libs |
| libboost-serialization1.83.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0; trace /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 | broadcom,static,vs | libboost-serialization1.83.0_libs |
| libbsd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /usr/lib/x86_64-linux-gnu/libbsd.so.0 | broadcom,static,vs | libbsd0_libs |
| libc-bin | 1: trace /usr/lib/locale/C.utf8/LC_CTYPE | broadcom,vs | libc-bin_locale |
| libc6 | 9: ELF-needed /lib64/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libc.so.6 by /usr/bin/bash,/usr/bin/buffermgrd | broadcom,static,vs | libc6_gconv libc6_iconv-config libc6_libs |
| libcom-err2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /usr/lib/x86_64-linux-gnu/libcom_err.so.2 | broadcom,static,vs | libcom-err2_libs |
| libdbus-1-3 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-1.so.3 by /usr/sbin/wpa_supplicant; ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-1.so.3.38.3 by /usr/sbin/wpa_supplicant | static | libdbus-1-3_libs |
| libestr0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0 by /usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0.0.0 by /usr/sbin/rsyslogd; trace /lib/x86_64-linux-gnu/libestr.so.0 | broadcom,static,vs | libestr0_libs |
| libexpat1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1 by /usr/bin/python3.14; ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1.11.2 by /usr/bin/python3.14; trace /lib/x86_64-linux-gnu/libexpat.so.1 | broadcom,static,vs | libexpat1_libs |
| libfastjson4 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libfastjson.so.4 by /usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libfastjson.so.4.3.0 by /usr/sbin/rsyslogd; trace /lib/x86_64-linux-gnu/libfastjson.so.4 | broadcom,static,vs | libfastjson4_libs |
| libffi8 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libffi.so.8 by /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8; ELF-needed /usr/lib/x86_64-linux-gnu/libffi.so.8.2.0 by /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8; trace /lib/x86_64-linux-gnu/libffi.so.8 | broadcom,static,vs | libffi8_libs |
| libgcc-s1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libgcc_s.so.1 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; trace /usr/lib/x86_64-linux-gnu/libgcc_s.so.1 | broadcom,static,vs | libgcc-s1_libs |
| libgmp10 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libgmp.so.10 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; ELF-needed /usr/lib/x86_64-linux-gnu/libgmp.so.10.5.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; trace /usr/lib/x86_64-linux-gnu/libgmp.so.10 | broadcom,static,vs | libgmp10_libs |
| libgnutls30t64 | 5: ELF-needed /usr/lib/x86_64-linux-gnu/libgnutls.so.30 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; ELF-needed /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; trace /etc/gnutls/config | broadcom,static,vs | libgnutls30t64_libs |
| libgssapi-krb5-2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libgssapi_krb5.so.2 | broadcom,static,vs | libgssapi-krb5-2_libs |
| libhiredis1.1.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libhiredis.so.1.1.0 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; trace /lib/x86_64-linux-gnu/libhiredis.so.1.1.0; trace /usr/lib/x86_64-linux-gnu/libhiredis.so.1.1.0 | broadcom,static,vs | libhiredis1.1.0_libs |
| libhogweed6t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libhogweed.so.6 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libhogweed.so.6.11 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libhogweed.so.6 | broadcom,static,vs | libhogweed6t64_libs |
| libidn2-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libidn2.so.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libidn2.so.0 | broadcom,static,vs | libidn2-0_libs |
| libjansson4 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libjansson.so.4 by /usr/bin/tlm_teamd; ELF-needed /usr/lib/x86_64-linux-gnu/libjansson.so.4.14.0 by /usr/bin/tlm_teamd | static | libjansson4_libs |
| libk5crypto3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libk5crypto.so.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /lib/x86_64-linux-gnu/libk5crypto.so.3 | broadcom,static,vs | libk5crypto3_libs |
| libkeyutils1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkeyutils.so.1 by /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libkeyutils.so.1.10 by /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /lib/x86_64-linux-gnu/libkeyutils.so.1 | broadcom,static,vs | libkeyutils1_libs |
| libkrb5-3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5.so.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2; ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2; trace /lib/x86_64-linux-gnu/libkrb5.so.3 | broadcom,static,vs | libkrb5-3_libs |
| libkrb5support0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5support.so.0 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1; ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5support.so.0.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1; trace /lib/x86_64-linux-gnu/libkrb5support.so.0 | broadcom,static,vs | libkrb5support0_libs |
| libmd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmd.so.0 by /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2; ELF-needed /usr/lib/x86_64-linux-gnu/libmd.so.0.1.0 by /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2; trace /usr/lib/x86_64-linux-gnu/libmd.so.0 | broadcom,static,vs | libmd0_libs |
| libmount1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1 by /usr/bin/mount; ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0 by /usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libmount.so.1 | broadcom,static,vs | libmount1_libs |
| libnettle8t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8.11 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; trace /lib/x86_64-linux-gnu/libnettle.so.8 | broadcom,static,vs | libnettle8t64_libs |
| libnl-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200.26.0 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; trace /lib/x86_64-linux-gnu/libnl-3.so.200 | broadcom,static,vs | libnl-3-200_libs |
| libnl-genl-3-200 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-genl-3.so.200 by /usr/sbin/wpa_supplicant; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-genl-3.so.200.26.0 by /usr/sbin/wpa_supplicant | static | libnl-genl-3-200_libs |
| libnl-nf-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libnl-nf-3.so.200 | broadcom,static,vs | libnl-nf-3-200_libs |
| libnl-route-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200.26.0 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; trace /lib/x86_64-linux-gnu/libnl-route-3.so.200 | broadcom,static,vs | libnl-route-3-200_libs |
| libnorm1t64 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libnorm.so.1 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libnorm.so.1; trace /usr/lib/x86_64-linux-gnu/libnorm.so.1 | broadcom,static,vs | libnorm1t64_libs |
| libp11-kit0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libp11-kit.so.0 | broadcom,static,vs | libp11-kit0_libs |
| libpcre2-8-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0.14.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; trace /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 | broadcom,static,vs | libpcre2-8-0_libs |
| libpcsclite1 | 1: ELF-needed /usr/lib/x86_64-linux-gnu/libpcsclite.so.1 by /usr/sbin/wpa_supplicant | static | libpcsclite1_libs |
| libpgm-5.3-0t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0.0.128 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libpgm-5.3.so.0 | broadcom,static,vs | libpgm-5.3-0t64_libs |
| libproc2-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0 by /usr/bin/pgrep,/usr/bin/ps; ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0.0.2 by /usr/bin/pgrep,/usr/bin/ps; trace /usr/lib/x86_64-linux-gnu/libproc2.so.0 | broadcom,static,vs | libproc2-0_libs |
| libpython3.14-minimal | 23: trace /usr/lib/python3.14/collections/__init__.py; trace /usr/lib/python3.14/contextlib.py; trace /usr/lib/python3.14/copyreg.py | broadcom,vs | libpython3.14-minimal_libs |
| libreadline8t64 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libreadline.so.8 by /usr/sbin/wpa_cli; ELF-needed /usr/lib/x86_64-linux-gnu/libreadline.so.8.3 by /usr/sbin/wpa_cli | static | libreadline8t64_libs |
| librelp0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; trace /lib/x86_64-linux-gnu/librelp.so.0 | broadcom,static,vs | librelp0_libs |
| libselinux1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libselinux.so.1 by /usr/bin/gnucp,/usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libselinux.so.1 | broadcom,static,vs | libselinux1_libs |
| libsodium23 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23.3.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libsodium.so.23 | broadcom,static,vs | libsodium23_libs |
| libssl3t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcrypto.so.3 by /usr/bin/wpa_passphrase,/usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; ELF-needed /usr/lib/x86_64-linux-gnu/libssl.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1,/usr/sbin/wpa_supplicant; trace /usr/lib/x86_64-linux-gnu/libcrypto.so.3 | broadcom,static,vs | libssl3t64_libs |
| libstdc++6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6.0.35 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; trace /usr/lib/x86_64-linux-gnu/libstdc++.so.6 | broadcom,static,vs | libstdc++6_libs |
| libsystemd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0.42.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/x86_64-linux-gnu/libsystemd.so.0 | broadcom,static,vs | libsystemd0_libs |
| libtasn1-6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6.6.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libtasn1.so.6 | broadcom,static,vs | libtasn1-6_libs |
| libtinfo6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6 by /usr/bin/bash,/usr/bin/more; ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6.6 by /usr/bin/bash,/usr/bin/more; trace /usr/lib/x86_64-linux-gnu/libtinfo.so.6 | broadcom,static,vs | libtinfo6_libs |
| libunistring5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5.2.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; trace /lib/x86_64-linux-gnu/libunistring.so.5 | broadcom,static,vs | libunistring5_libs |
| libuuid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1.3.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; trace /usr/lib/x86_64-linux-gnu/libuuid.so.1 | broadcom,static,vs | libuuid1_libs |
| libxxhash0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0.8.3 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; trace /usr/lib/x86_64-linux-gnu/libxxhash.so.0 | broadcom,static,vs | libxxhash0_libs |
| libzmq5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libzmq.so.5 | broadcom,static,vs | libzmq5_libs |
| libzstd1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1.5.7 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; trace /usr/lib/x86_64-linux-gnu/libzstd.so.1 | broadcom,static,vs | libzstd1_libs |
| mount | 1: trace /usr/bin/mount | broadcom,vs | mount_bins |
| procps | 2: trace /usr/bin/pgrep; trace /usr/bin/ps | broadcom,vs | procps_bins procps_ps-bin |
| python3-minimal | 1: trace /usr/bin/python3 | broadcom,vs | python3-minimal_python3 |
| python3.14-minimal | 1: trace /usr/bin/python3.14 | broadcom,vs | python3.14-minimal_bins |
| rsyslog | 4: trace /etc/rsyslog.conf; trace /usr/lib/x86_64-linux-gnu/rsyslog/imuxsock.so; trace /usr/lib/x86_64-linux-gnu/rsyslog/lmnet.so | broadcom,vs | rsyslog_bins rsyslog_config rsyslog_modules |
| rsyslog-relp | 1: trace /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so | broadcom,vs | rsyslog-relp_modules |
| rust-coreutils | 8: trace /usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/cargo/bin/coreutils/chmod; trace /usr/lib/cargo/bin/coreutils/env | broadcom,vs | NO-SDF |
| sysvinit-utils | 2: trace /usr/bin/pidof; trace /usr/sbin/killall5 | broadcom,vs | sysvinit-utils_bins |
| util-linux | 1: trace /usr/bin/logger | broadcom,vs | util-linux_logger |
| zlib1g | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libz.so.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libcrypto.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libz.so.1.3.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libcrypto.so.3; trace /usr/lib/x86_64-linux-gnu/libz.so.1 | broadcom,static,vs | zlib1g_libs |

## Used paths no slice covers (they would be missing from a chiselled rock)

- `/etc/gnutls/config` (libgnutls30t64)

## Non-archive files used (self-built debs, wheels, generated)

- `/`  [broadcom,vs]
- `/etc/group`  [broadcom,vs]
- `/etc/hostname`  [broadcom,vs]
- `/etc/hosts`  [broadcom,vs]
- `/etc/ld.so.cache`  [broadcom,vs]
- `/etc/localtime`  [broadcom,vs]
- `/etc/nsswitch.conf`  [broadcom,vs]
- `/etc/passwd`  [broadcom,vs]
- `/etc/resolv.conf`  [broadcom,vs]
- `/etc/rsyslog.d`  [broadcom,vs]
- `/etc/supervisor/critical_processes`  [vs]
- `/lib/x86_64-linux-gnu/libswsscommon.so.0`  [broadcom,vs]
- `/lib/x86_64-linux-gnu/libyang.so.3`  [broadcom,vs]
- `/run/redis/sonic-db/database_config.json`  [broadcom,vs]
- `/usr/bin/macsecmgrd`  [broadcom,vs]
- `/usr/bin/pebble`  [broadcom,vs]
- `/usr/bin/start.sh`  [broadcom,vs]
- `/usr/bin/supervisor-proc-exit-listener-rs`  [vs]
- `/usr/lib/python3.14`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/contextlib.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/copyreg.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/enum.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/fnmatch.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/functools.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/glob.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/keyword.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/linecache.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/operator.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/reprlib.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/types.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/collections/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/encodings`  [broadcom,vs]
- `/usr/lib/python3.14/encodings/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/encodings/__pycache__/aliases.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/encodings/__pycache__/utf_8.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/lib-dynload`  [broadcom,vs]
- `/usr/lib/python3.14/pathlib`  [broadcom,vs]
- `/usr/lib/python3.14/pathlib/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/pathlib/__pycache__/_os.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/re`  [broadcom,vs]
- `/usr/lib/python3.14/re/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/re/__pycache__/_casefix.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/re/__pycache__/_compiler.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/re/__pycache__/_constants.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/re/__pycache__/_parser.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/site-packages`  [broadcom,vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common`  [broadcom,vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__init__.py` (wheel) [broadcom,vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/__init__.cpython-314.pyc` (wheel) [broadcom,vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/logger.cpython-314.pyc` (wheel) [broadcom,vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/logger.py` (wheel) [broadcom,vs]
- `/usr/lib/python3/dist-packages`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libyang.so.3.9.14`  [broadcom,vs]
- `/usr/share/sonic/templates/syslog-layer.yaml`  [broadcom,vs]
- `/var/lib/pebble/default`  [broadcom,vs]
- `/var/lib/pebble/default/.pebble.state`  [broadcom,vs]
- `/var/lib/pebble/default/layers`  [broadcom,vs]
- `/var/lib/pebble/default/layers/001-rockcraft-docker-macsec.yaml`  [broadcom,vs]
- `/var/run/redis/sonic-db/database_config.json`  [broadcom,vs]

## Traced but absent from this rootfs (failed probes, or build differences: review)

- `/etc/libnl/classid` [broadcom,vs]
- `/etc/supervisor/watchdog_processes` [vs]
- `/lib/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/lib/libnuma.so` [broadcom,vs]
- `/lib/libnuma.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libestr.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libexpat.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libswsscommon.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libestr.so.0` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libexpat.so.1` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libswsscommon.so.0` [vs]
- `/lib/x86_64-linux-gnu/libnuma.so` [broadcom,vs]
- `/lib/x86_64-linux-gnu/libnuma.so.1` [broadcom,vs]
- `/root/.config/pebble/cli.json` [broadcom,vs]
- `/runc` [broadcom,vs]
- `/tmp/rd` [broadcom,vs]
- `/usr/bin/pybuilddir.txt` [broadcom,vs]
- `/usr/bin/python3.14._pth` [broadcom,vs]
- `/usr/bin/python3._pth` [broadcom,vs]
- `/usr/bin/pyvenv.cfg` [broadcom,vs]
- `/usr/lib/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/usr/lib/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/usr/lib/libnuma.so` [broadcom,vs]
- `/usr/lib/libnuma.so.1` [broadcom,vs]
- `/usr/lib/locale/C.UTF-8/LC_CTYPE` [broadcom,vs]
- `/usr/lib/locale/locale-archive` [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/contextlib.cpython-314.pyc.123235654317568` [broadcom]
- `/usr/lib/python3.14/__pycache__/contextlib.cpython-314.pyc.135626566841856` [vs]
- `/usr/lib/python3.14/__pycache__/copyreg.cpython-314.pyc.123235653873616` [broadcom]
- `/usr/lib/python3.14/__pycache__/copyreg.cpython-314.pyc.135626566381520` [vs]
- `/usr/lib/python3.14/__pycache__/enum.cpython-314.pyc.123235653863824` [broadcom]
- `/usr/lib/python3.14/__pycache__/enum.cpython-314.pyc.135626566371728` [vs]
- `/usr/lib/python3.14/__pycache__/fnmatch.cpython-314.pyc.123235653866224` [broadcom]
- `/usr/lib/python3.14/__pycache__/fnmatch.cpython-314.pyc.135626566374128` [vs]
- `/usr/lib/python3.14/__pycache__/functools.cpython-314.pyc.123235653649440` [broadcom]
- `/usr/lib/python3.14/__pycache__/functools.cpython-314.pyc.135626566157344` [vs]
- `/usr/lib/python3.14/__pycache__/glob.cpython-314.pyc.123235654303344` [broadcom]
- `/usr/lib/python3.14/__pycache__/glob.cpython-314.pyc.135626566827632` [vs]
- `/usr/lib/python3.14/__pycache__/keyword.cpython-314.pyc.123235653861808` [broadcom]
- `/usr/lib/python3.14/__pycache__/keyword.cpython-314.pyc.135626566369712` [vs]
- `/usr/lib/python3.14/__pycache__/linecache.cpython-314.pyc.123235654314096` [broadcom]
- `/usr/lib/python3.14/__pycache__/linecache.cpython-314.pyc.135626566838384` [vs]
- `/usr/lib/python3.14/__pycache__/operator.cpython-314.pyc.123235654317344` [broadcom]
- `/usr/lib/python3.14/__pycache__/operator.cpython-314.pyc.135626566841632` [vs]
- `/usr/lib/python3.14/__pycache__/reprlib.cpython-314.pyc.123235653861904` [broadcom]
- `/usr/lib/python3.14/__pycache__/reprlib.cpython-314.pyc.135626566369808` [vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc` [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc.123235654314096` [broadcom]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc.135626566838384` [vs]
- `/usr/lib/python3.14/__pycache__/types.cpython-314.pyc.123235653864304` [broadcom]
- `/usr/lib/python3.14/__pycache__/types.cpython-314.pyc.135626566372208` [vs]
- `/usr/lib/python3.14/collections/__pycache__/__init__.cpython-314.pyc.123235653212784` [broadcom]
- `/usr/lib/python3.14/collections/__pycache__/__init__.cpython-314.pyc.135626565720688` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/__init__.cpython-314.pyc.123235655673408` [broadcom]
- `/usr/lib/python3.14/encodings/__pycache__/__init__.cpython-314.pyc.135626568197696` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/aliases.cpython-314.pyc.123235655678112` [broadcom]
- `/usr/lib/python3.14/encodings/__pycache__/aliases.cpython-314.pyc.135626568202400` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/utf_8.cpython-314.pyc.123235655678224` [broadcom]
- `/usr/lib/python3.14/encodings/__pycache__/utf_8.cpython-314.pyc.135626568202512` [vs]
- `/usr/lib/python3.14/pathlib/__pycache__/__init__.cpython-314.pyc.123235654314880` [broadcom]
- `/usr/lib/python3.14/pathlib/__pycache__/__init__.cpython-314.pyc.135626566839168` [vs]
- `/usr/lib/python3.14/pathlib/__pycache__/_os.cpython-314.pyc.123235653659296` [broadcom]
- `/usr/lib/python3.14/pathlib/__pycache__/_os.cpython-314.pyc.135626566167200` [vs]
- `/usr/lib/python3.14/re/__pycache__/__init__.cpython-314.pyc.123235653213568` [broadcom]
- `/usr/lib/python3.14/re/__pycache__/__init__.cpython-314.pyc.135626565721472` [vs]
- `/usr/lib/python3.14/re/__pycache__/_casefix.cpython-314.pyc.123235653658400` [broadcom]
- `/usr/lib/python3.14/re/__pycache__/_casefix.cpython-314.pyc.135626566166304` [vs]
- `/usr/lib/python3.14/re/__pycache__/_compiler.cpython-314.pyc.123235653654592` [broadcom]
- `/usr/lib/python3.14/re/__pycache__/_compiler.cpython-314.pyc.135626566162496` [vs]
- `/usr/lib/python3.14/re/__pycache__/_constants.cpython-314.pyc.123235653658512` [broadcom]
- `/usr/lib/python3.14/re/__pycache__/_constants.cpython-314.pyc.135626566166416` [vs]
- `/usr/lib/python3.14/re/__pycache__/_parser.cpython-314.pyc.123235653654928` [broadcom]
- `/usr/lib/python3.14/re/__pycache__/_parser.cpython-314.pyc.135626566162832` [vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/logger.cpython-314.pyc.123235653838896` [broadcom]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/logger.cpython-314.pyc.135626566297648` [vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so.1` [broadcom,vs]
- `/usr/pyvenv.cfg` [broadcom,vs]
- `/usr/share/coreutils/locales/cat/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/chmod/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/env/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/ls/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/sleep/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/tail/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/touch/en-US.ftl` [broadcom,vs]
- `/usr/share/locale/locale.alias` [broadcom,vs]
- `/var/lib/crypto-config/profiles/current/gnutls.conf` [broadcom,vs]
- `/var/lib/docker/overlay2/12cb937e0b5ab2d98c58e3dba0428d5dc0f6d1a284c50cda076497361703f4c9/merged` [vs]
- `/var/lib/docker/overlay2/f6aeda2c193671a019e12ff93ae3c6d4d6e21a76dd5a44eb2d550c8c9aac59eb/merged` [broadcom]
- `/var/lib/pebble/default/.pebble.state.106325749~` [vs]
- `/var/lib/pebble/default/.pebble.state.1089177157~` [vs]
- `/var/lib/pebble/default/.pebble.state.1102907471~` [vs]
- `/var/lib/pebble/default/.pebble.state.1148843879~` [vs]
- `/var/lib/pebble/default/.pebble.state.1199904794~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1214587559~` [vs]
- `/var/lib/pebble/default/.pebble.state.1223799228~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1241441776~` [vs]
- `/var/lib/pebble/default/.pebble.state.1264708422~` [vs]
- `/var/lib/pebble/default/.pebble.state.1320615389~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1324020562~` [vs]
- `/var/lib/pebble/default/.pebble.state.1337728639~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1378348510~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1417485749~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1417745677~` [vs]
- `/var/lib/pebble/default/.pebble.state.1451414918~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1477111642~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.148251155~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1499975441~` [vs]
- `/var/lib/pebble/default/.pebble.state.1511494930~` [vs]
- `/var/lib/pebble/default/.pebble.state.154697282~` [vs]
- `/var/lib/pebble/default/.pebble.state.1586291423~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1616538947~` [vs]
- `/var/lib/pebble/default/.pebble.state.1679504754~` [vs]
- `/var/lib/pebble/default/.pebble.state.1738887775~` [vs]
- `/var/lib/pebble/default/.pebble.state.1808608633~` [vs]
- `/var/lib/pebble/default/.pebble.state.182268487~` [vs]
- `/var/lib/pebble/default/.pebble.state.1829668876~` [vs]
- `/var/lib/pebble/default/.pebble.state.1837184071~` [vs]
- `/var/lib/pebble/default/.pebble.state.188881469~` [vs]
- `/var/lib/pebble/default/.pebble.state.19324670~` [vs]
- `/var/lib/pebble/default/.pebble.state.1952199217~` [vs]
- `/var/lib/pebble/default/.pebble.state.1957162259~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1962217730~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1967053428~` [vs]
- `/var/lib/pebble/default/.pebble.state.2064048872~` [vs]
- `/var/lib/pebble/default/.pebble.state.2098520563~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2132613469~` [vs]
- `/var/lib/pebble/default/.pebble.state.2160100907~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2197870934~` [vs]
- `/var/lib/pebble/default/.pebble.state.2233124202~` [vs]
- `/var/lib/pebble/default/.pebble.state.224863287~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2269663971~` [vs]
- `/var/lib/pebble/default/.pebble.state.2285012572~` [vs]
- `/var/lib/pebble/default/.pebble.state.2295388493~` [vs]
- `/var/lib/pebble/default/.pebble.state.2310093688~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2322144475~` [vs]
- `/var/lib/pebble/default/.pebble.state.2348564133~` [vs]
- `/var/lib/pebble/default/.pebble.state.2363545852~` [vs]
- `/var/lib/pebble/default/.pebble.state.2371462950~` [vs]
- `/var/lib/pebble/default/.pebble.state.2418500434~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2424886219~` [vs]
- `/var/lib/pebble/default/.pebble.state.2463966810~` [vs]
- `/var/lib/pebble/default/.pebble.state.2478534922~` [vs]
- `/var/lib/pebble/default/.pebble.state.2550990437~` [vs]
- `/var/lib/pebble/default/.pebble.state.258222032~` [vs]
- `/var/lib/pebble/default/.pebble.state.2594136013~` [vs]
- `/var/lib/pebble/default/.pebble.state.261571205~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2616429075~` [vs]
- `/var/lib/pebble/default/.pebble.state.2616511637~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2643695489~` [vs]
- `/var/lib/pebble/default/.pebble.state.2644023510~` [vs]
- `/var/lib/pebble/default/.pebble.state.2645720505~` [vs]
- `/var/lib/pebble/default/.pebble.state.2645862893~` [vs]
- `/var/lib/pebble/default/.pebble.state.2671803266~` [vs]
- `/var/lib/pebble/default/.pebble.state.2711292027~` [vs]
- `/var/lib/pebble/default/.pebble.state.2719341048~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2726556730~` [vs]
- `/var/lib/pebble/default/.pebble.state.2744863104~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2788625122~` [vs]
- `/var/lib/pebble/default/.pebble.state.2795061089~` [vs]
- `/var/lib/pebble/default/.pebble.state.2874349405~` [vs]
- `/var/lib/pebble/default/.pebble.state.2889937593~` [vs]
- `/var/lib/pebble/default/.pebble.state.2898923626~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2941983261~` [vs]
- `/var/lib/pebble/default/.pebble.state.2945120357~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2964499703~` [vs]
- `/var/lib/pebble/default/.pebble.state.2971294465~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3032168033~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3052891183~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.309122670~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3103141207~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3104001615~` [vs]
- `/var/lib/pebble/default/.pebble.state.3123469771~` [vs]
- `/var/lib/pebble/default/.pebble.state.3148427543~` [vs]
- `/var/lib/pebble/default/.pebble.state.3149211819~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3158271762~` [vs]
- `/var/lib/pebble/default/.pebble.state.3197883959~` [vs]
- `/var/lib/pebble/default/.pebble.state.319886165~` [vs]
- `/var/lib/pebble/default/.pebble.state.3213589553~` [vs]
- `/var/lib/pebble/default/.pebble.state.3228304546~` [vs]
- `/var/lib/pebble/default/.pebble.state.326877330~` [vs]
- `/var/lib/pebble/default/.pebble.state.3305268134~` [vs]
- `/var/lib/pebble/default/.pebble.state.3339971819~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3359192276~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3371252085~` [vs]
- `/var/lib/pebble/default/.pebble.state.3372384488~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3413743393~` [vs]
- `/var/lib/pebble/default/.pebble.state.3424942306~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3432096146~` [vs]
- `/var/lib/pebble/default/.pebble.state.3435075762~` [vs]
- `/var/lib/pebble/default/.pebble.state.3440874138~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3471184968~` [vs]
- `/var/lib/pebble/default/.pebble.state.3506931603~` [vs]
- `/var/lib/pebble/default/.pebble.state.3520912756~` [vs]
- `/var/lib/pebble/default/.pebble.state.3522083806~` [vs]
- `/var/lib/pebble/default/.pebble.state.3528238232~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3528557265~` [vs]
- `/var/lib/pebble/default/.pebble.state.3542299832~` [vs]
- `/var/lib/pebble/default/.pebble.state.3621940506~` [vs]
- `/var/lib/pebble/default/.pebble.state.3679415708~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3685147142~` [vs]
- `/var/lib/pebble/default/.pebble.state.3711139813~` [vs]
- `/var/lib/pebble/default/.pebble.state.3713935745~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3719290285~` [vs]
- `/var/lib/pebble/default/.pebble.state.3735719515~` [vs]
- `/var/lib/pebble/default/.pebble.state.3784685701~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3856241126~` [vs]
- `/var/lib/pebble/default/.pebble.state.388663101~` [vs]
- `/var/lib/pebble/default/.pebble.state.3920800709~` [vs]
- `/var/lib/pebble/default/.pebble.state.3950888252~` [vs]
- `/var/lib/pebble/default/.pebble.state.3969978651~` [vs]
- `/var/lib/pebble/default/.pebble.state.3975052577~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3981369812~` [vs]
- `/var/lib/pebble/default/.pebble.state.4025348558~` [vs]
- `/var/lib/pebble/default/.pebble.state.4052706207~` [vs]
- `/var/lib/pebble/default/.pebble.state.4055296172~` [vs]
- `/var/lib/pebble/default/.pebble.state.4154068464~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4159674954~` [vs]
- `/var/lib/pebble/default/.pebble.state.4198623460~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4234331234~` [vs]
- `/var/lib/pebble/default/.pebble.state.430372336~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.45663959~` [vs]
- `/var/lib/pebble/default/.pebble.state.493576887~` [vs]
- `/var/lib/pebble/default/.pebble.state.494652145~` [vs]
- `/var/lib/pebble/default/.pebble.state.562015664~` [vs]
- `/var/lib/pebble/default/.pebble.state.564451431~` [vs]
- `/var/lib/pebble/default/.pebble.state.600368033~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.66103859~` [vs]
- `/var/lib/pebble/default/.pebble.state.798968099~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.803023867~` [vs]
- `/var/lib/pebble/default/.pebble.state.859447171~` [vs]
- `/var/lib/pebble/default/.pebble.state.868448359~` [vs]
- `/var/lib/pebble/default/.pebble.state.881992098~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.900460301~` [vs]
- `/var/lib/pebble/default/.pebble.state.91066538~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.911476181~` [vs]
- `/var/lib/pebble/default/.pebble.state.914530683~` [vs]
- `/var/lib/pebble/default/.pebble.state.941543935~` [vs]
- `/var/lib/pebble/default/.pebble.state.951994712~` [vs]
- `/var/lib/pebble/default/.pebble.state.989152622~` [vs]

## Missing libraries (NEEDED but not found in rootfs)

- `?libteam.so.5 (needed by /usr/bin/teamsyncd)`
- `?libteamdctl.so.0 (needed by /usr/bin/teamsyncd, /usr/bin/tlm_teamd)`

## Diff against /home/yan.jiang@canonical.com/repos/sonic-buildimage/dockers/docker-macsec/rockcraft.yaml

Unused (in recipe, no evidence): iproute2, iputils-ping, jq, libdaemon0, libnl-cli-3-200, libprotobuf32t64, libpython3.14, libwrap0, net-tools, python3, python3-cffi-backend, python3-redis, python3-venv, python3-yaml, redis-tools

Used but not in recipe (came in as Depends): base-files, bash, coreutils-from-uutils, gnu-coreutils, grep, libacl1, libattr1, libblkid1, libbsd0, libc-bin, libc6, libcom-err2, libestr0, libexpat1, libfastjson4, libffi8, libgcc-s1, libgmp10, libgnutls30t64, libgssapi-krb5-2, libhogweed6t64, libidn2-0, libk5crypto3, libkeyutils1, libkrb5-3, libkrb5support0, libmd0, libmount1, libnettle8t64, libnl-3-200, libnl-genl-3-200, libnl-nf-3-200, libnl-route-3-200, libnorm1t64, libp11-kit0, libpcre2-8-0, libpgm-5.3-0t64, libproc2-0, libpython3.14-minimal, librelp0, libselinux1, libsodium23, libssl3t64, libstdc++6, libsystemd0, libtasn1-6, libtinfo6, libunistring5, libuuid1, libzstd1, mount, procps, python3-minimal, python3.14-minimal, rust-coreutils, sysvinit-utils, util-linux, zlib1g
