# Real dependencies: /home/yan.jiang@canonical.com/.cache/rockdeps/batch2/reports-2b/sysmgr.rootfs-pruned.tar

| package | evidence (count, sample) | platforms | covering slices |
|---|---|---|---|
| base-files | 1: trace /etc/host.conf | broadcom,vs | base-files_release-info |
| bash | 1: trace /usr/bin/bash | broadcom,vs | bash_bins |
| coreutils-from-uutils | 11: trace /usr/bin/cat; trace /usr/bin/chmod; trace /usr/bin/cp | broadcom,vs | NO-SDF |
| gnu-coreutils | 2: trace /usr/bin/gnucp; trace /usr/bin/gnurm | broadcom,vs | gnu-coreutils_cp-bin gnu-coreutils_rm-bin |
| grep | 1: trace /usr/bin/grep | broadcom,vs | grep_bins |
| libacl1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1.1.2302 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libacl.so.1 | broadcom,static,vs | libacl1_libs |
| libattr1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1.1.2502 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libattr.so.1 | broadcom,static,vs | libattr1_libs |
| libblkid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1.1.0 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; trace /usr/lib/x86_64-linux-gnu/libblkid.so.1 | broadcom,static,vs | libblkid1_libs |
| libboost-serialization1.83.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 by /usr/bin/eventd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0; trace /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 | broadcom,static,vs | libboost-serialization1.83.0_libs |
| libbsd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /usr/lib/x86_64-linux-gnu/libbsd.so.0 | broadcom,static,vs | libbsd0_libs |
| libc-bin | 1: trace /usr/lib/locale/C.utf8/LC_CTYPE | broadcom,vs | libc-bin_locale |
| libc6 | 11: ELF-needed /lib64/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/eventd; ELF-needed /usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/eventd; ELF-needed /usr/lib/x86_64-linux-gnu/libc.so.6 by /usr/bin/bash,/usr/bin/eventd | broadcom,static,vs | libc6_gconv libc6_iconv-config libc6_libs |
| libcom-err2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /usr/lib/x86_64-linux-gnu/libcom_err.so.2 | broadcom,static,vs | libcom-err2_libs |
| libdbus-1-3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-1.so.3 by /usr/lib/x86_64-linux-gnu/libdbus-c++-1.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-1.so.3.38.3 by /usr/lib/x86_64-linux-gnu/libdbus-c++-1.so.0.0.0; trace /lib/x86_64-linux-gnu/libdbus-1.so.3 | broadcom,static,vs | libdbus-1-3_libs |
| libdbus-c++-1-0v5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-c++-1.so.0 by /usr/bin/rebootbackend; ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-c++-1.so.0.0.0 by /usr/bin/rebootbackend; trace /lib/x86_64-linux-gnu/libdbus-c++-1.so.0 | broadcom,static,vs | libdbus-c++-1-0v5_libs |
| libestr0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0 by /usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0.0.0 by /usr/sbin/rsyslogd; trace /lib/x86_64-linux-gnu/libestr.so.0 | broadcom,static,vs | libestr0_libs |
| libexpat1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0; ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1.11.2 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0; trace /lib/x86_64-linux-gnu/libexpat.so.1 | broadcom,static,vs | libexpat1_libs |
| libfastjson4 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libfastjson.so.4 by /usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libfastjson.so.4.3.0 by /usr/sbin/rsyslogd; trace /lib/x86_64-linux-gnu/libfastjson.so.4 | broadcom,static,vs | libfastjson4_libs |
| libffi8 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libffi.so.8 by /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8; ELF-needed /usr/lib/x86_64-linux-gnu/libffi.so.8.2.0 by /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8; trace /lib/x86_64-linux-gnu/libffi.so.8 | broadcom,static,vs | libffi8_libs |
| libgcc-s1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libgcc_s.so.1 by /usr/bin/eventd,/usr/bin/eventdb; trace /usr/lib/x86_64-linux-gnu/libgcc_s.so.1 | broadcom,static,vs | libgcc-s1_libs |
| libgmp10 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libgmp.so.10 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; ELF-needed /usr/lib/x86_64-linux-gnu/libgmp.so.10.5.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; trace /usr/lib/x86_64-linux-gnu/libgmp.so.10 | broadcom,static,vs | libgmp10_libs |
| libgnutls30t64 | 5: ELF-needed /usr/lib/x86_64-linux-gnu/libgnutls.so.30 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; ELF-needed /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; trace /etc/gnutls/config | broadcom,static,vs | libgnutls30t64_libs |
| libgssapi-krb5-2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libgssapi_krb5.so.2 | broadcom,static,vs | libgssapi-krb5-2_libs |
| libhiredis1.1.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libhiredis.so.1.1.0 by /usr/bin/rebootbackend,/usr/lib/python3/dist-packages/swsscommon/_swsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libhiredis.so.1.1.0; trace /usr/lib/x86_64-linux-gnu/libhiredis.so.1.1.0 | broadcom,static,vs | libhiredis1.1.0_libs |
| libhogweed6t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libhogweed.so.6 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libhogweed.so.6.11 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libhogweed.so.6 | broadcom,static,vs | libhogweed6t64_libs |
| libidn2-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libidn2.so.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libidn2.so.0 | broadcom,static,vs | libidn2-0_libs |
| libk5crypto3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libk5crypto.so.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /lib/x86_64-linux-gnu/libk5crypto.so.3 | broadcom,static,vs | libk5crypto3_libs |
| libkeyutils1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkeyutils.so.1 by /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libkeyutils.so.1.10 by /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /lib/x86_64-linux-gnu/libkeyutils.so.1 | broadcom,static,vs | libkeyutils1_libs |
| libkrb5-3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5.so.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2; ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2; trace /lib/x86_64-linux-gnu/libkrb5.so.3 | broadcom,static,vs | libkrb5-3_libs |
| libkrb5support0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5support.so.0 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1; ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5support.so.0.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1; trace /lib/x86_64-linux-gnu/libkrb5support.so.0 | broadcom,static,vs | libkrb5support0_libs |
| libmd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmd.so.0 by /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2; ELF-needed /usr/lib/x86_64-linux-gnu/libmd.so.0.1.0 by /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2; trace /usr/lib/x86_64-linux-gnu/libmd.so.0 | broadcom,static,vs | libmd0_libs |
| libmount1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1 by /usr/bin/mount; ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0 by /usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libmount.so.1 | broadcom,static,vs | libmount1_libs |
| libnettle8t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8.11 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; trace /lib/x86_64-linux-gnu/libnettle.so.8 | broadcom,static,vs | libnettle8t64_libs |
| libnl-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200 by /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0,/usr/lib/x86_64-linux-gnu/libnl-route-3.so.200.26.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200.26.0 by /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0,/usr/lib/x86_64-linux-gnu/libnl-route-3.so.200.26.0; trace /lib/x86_64-linux-gnu/libnl-3.so.200 | broadcom,static,vs | libnl-3-200_libs |
| libnl-nf-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libnl-nf-3.so.200 | broadcom,static,vs | libnl-nf-3-200_libs |
| libnl-route-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200 by /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200.26.0 by /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libnl-route-3.so.200 | broadcom,static,vs | libnl-route-3-200_libs |
| libnorm1t64 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libnorm.so.1 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libnorm.so.1; trace /usr/lib/x86_64-linux-gnu/libnorm.so.1 | broadcom,static,vs | libnorm1t64_libs |
| libp11-kit0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libp11-kit.so.0 | broadcom,static,vs | libp11-kit0_libs |
| libpcre2-8-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0.14.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; trace /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 | broadcom,static,vs | libpcre2-8-0_libs |
| libpgm-5.3-0t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0.0.128 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libpgm-5.3.so.0 | broadcom,static,vs | libpgm-5.3-0t64_libs |
| libproc2-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0 by /usr/bin/pgrep,/usr/bin/ps; ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0.0.2 by /usr/bin/pgrep,/usr/bin/ps; trace /usr/lib/x86_64-linux-gnu/libproc2.so.0 | broadcom,static,vs | libproc2-0_libs |
| libprotobuf32t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libprotobuf.so.32 by /usr/bin/rebootbackend; ELF-needed /usr/lib/x86_64-linux-gnu/libprotobuf.so.32.0.12 by /usr/bin/rebootbackend; trace /lib/x86_64-linux-gnu/libprotobuf.so.32 | broadcom,static,vs | libprotobuf32t64_libs |
| libpython3.14 | 1: ELF-needed /usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0 by /usr/lib/python3/dist-packages/swsscommon/_swsscommon.so.0.0.0 | static | libpython3.14_libs |
| libpython3.14-minimal | 23: trace /usr/lib/python3.14/collections/__init__.py; trace /usr/lib/python3.14/contextlib.py; trace /usr/lib/python3.14/copyreg.py | broadcom,vs | libpython3.14-minimal_libs |
| librelp0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; trace /lib/x86_64-linux-gnu/librelp.so.0 | broadcom,static,vs | librelp0_libs |
| libselinux1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libselinux.so.1 by /usr/bin/gnucp,/usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libselinux.so.1 | broadcom,static,vs | libselinux1_libs |
| libsodium23 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23.3.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libsodium.so.23 | broadcom,static,vs | libsodium23_libs |
| libssl3t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcrypto.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1,/usr/lib/x86_64-linux-gnu/libssl.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libssl.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; trace /usr/lib/x86_64-linux-gnu/libcrypto.so.3 | broadcom,static,vs | libssl3t64_libs |
| libstdc++6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6 by /usr/bin/eventd,/usr/bin/eventdb; ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6.0.35 by /usr/bin/eventd,/usr/bin/eventdb; trace /usr/lib/x86_64-linux-gnu/libstdc++.so.6 | broadcom,static,vs | libstdc++6_libs |
| libsystemd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0.42.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/x86_64-linux-gnu/libsystemd.so.0 | broadcom,static,vs | libsystemd0_libs |
| libtasn1-6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6.6.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libtasn1.so.6 | broadcom,static,vs | libtasn1-6_libs |
| libtinfo6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6 by /usr/bin/bash,/usr/bin/more; ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6.6 by /usr/bin/bash,/usr/bin/more; trace /usr/lib/x86_64-linux-gnu/libtinfo.so.6 | broadcom,static,vs | libtinfo6_libs |
| libunistring5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5.2.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; trace /lib/x86_64-linux-gnu/libunistring.so.5 | broadcom,static,vs | libunistring5_libs |
| libuuid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1.3.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; trace /usr/lib/x86_64-linux-gnu/libuuid.so.1 | broadcom,static,vs | libuuid1_libs |
| libxxhash0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0.8.3 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; trace /usr/lib/x86_64-linux-gnu/libxxhash.so.0 | broadcom,static,vs | libxxhash0_libs |
| libzmq5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5 by /usr/bin/eventd,/usr/bin/events_tool; ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5 by /usr/bin/eventd,/usr/bin/events_tool; trace /lib/x86_64-linux-gnu/libzmq.so.5 | broadcom,static,vs | libzmq5_libs |
| libzstd1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1.5.7 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; trace /usr/lib/x86_64-linux-gnu/libzstd.so.1 | broadcom,static,vs | libzstd1_libs |
| mount | 1: trace /usr/bin/mount | broadcom,vs | mount_bins |
| procps | 3: trace /usr/bin/kill; trace /usr/bin/pgrep; trace /usr/bin/ps | broadcom,vs | procps_bins procps_ps-bin |
| python3-minimal | 1: trace /usr/bin/python3 | broadcom,vs | python3-minimal_python3 |
| python3.14-minimal | 1: trace /usr/bin/python3.14 | broadcom,vs | python3.14-minimal_bins |
| rsyslog | 4: trace /etc/rsyslog.conf; trace /usr/lib/x86_64-linux-gnu/rsyslog/imuxsock.so; trace /usr/lib/x86_64-linux-gnu/rsyslog/lmnet.so | broadcom,vs | rsyslog_bins rsyslog_config rsyslog_modules |
| rsyslog-relp | 1: trace /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so | broadcom,vs | rsyslog-relp_modules |
| rust-coreutils | 10: trace /usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/cargo/bin/coreutils/chmod; trace /usr/lib/cargo/bin/coreutils/echo | broadcom,vs | NO-SDF |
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
- `/lib/x86_64-linux-gnu/librebootgnoi.so.0`  [broadcom,vs]
- `/lib/x86_64-linux-gnu/libswsscommon.so.0`  [broadcom,vs]
- `/lib/x86_64-linux-gnu/libyang.so.3`  [broadcom,vs]
- `/run/redis/sonic-db/database_config.json`  [broadcom,vs]
- `/usr/bin/pebble`  [broadcom,vs]
- `/usr/bin/rebootbackend`  [broadcom,vs]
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
- `/usr/lib/x86_64-linux-gnu/librebootgnoi.so.0.0.0`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libyang.so.3.9.14`  [broadcom,vs]
- `/usr/share/sonic/templates/syslog-layer.yaml`  [broadcom,vs]
- `/var/lib/pebble/default`  [broadcom,vs]
- `/var/lib/pebble/default/.pebble.state`  [broadcom,vs]
- `/var/lib/pebble/default/layers`  [broadcom,vs]
- `/var/lib/pebble/default/layers/001-rockcraft-docker-sysmgr.yaml`  [broadcom,vs]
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
- `/tmp/rockdeps-probe` [broadcom,vs]
- `/tmp/rockdeps-probe.d` [broadcom,vs]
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
- `/usr/lib/python3.14/__pycache__/contextlib.cpython-314.pyc.130201841579520` [vs]
- `/usr/lib/python3.14/__pycache__/copyreg.cpython-314.pyc.130201841119184` [vs]
- `/usr/lib/python3.14/__pycache__/enum.cpython-314.pyc.130201841109392` [vs]
- `/usr/lib/python3.14/__pycache__/fnmatch.cpython-314.pyc.130201841111792` [vs]
- `/usr/lib/python3.14/__pycache__/functools.cpython-314.pyc.130201840895008` [vs]
- `/usr/lib/python3.14/__pycache__/glob.cpython-314.pyc.130201841565296` [vs]
- `/usr/lib/python3.14/__pycache__/keyword.cpython-314.pyc.130201841107376` [vs]
- `/usr/lib/python3.14/__pycache__/linecache.cpython-314.pyc.130201841576048` [vs]
- `/usr/lib/python3.14/__pycache__/operator.cpython-314.pyc.130201841579296` [vs]
- `/usr/lib/python3.14/__pycache__/reprlib.cpython-314.pyc.130201841107472` [vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc` [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc.130201841576048` [vs]
- `/usr/lib/python3.14/__pycache__/types.cpython-314.pyc.130201841109872` [vs]
- `/usr/lib/python3.14/collections/__pycache__/__init__.cpython-314.pyc.130201840458352` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/__init__.cpython-314.pyc.130201842935360` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/aliases.cpython-314.pyc.130201842940064` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/utf_8.cpython-314.pyc.130201842940176` [vs]
- `/usr/lib/python3.14/pathlib/__pycache__/__init__.cpython-314.pyc.130201841576832` [vs]
- `/usr/lib/python3.14/pathlib/__pycache__/_os.cpython-314.pyc.130201840904864` [vs]
- `/usr/lib/python3.14/re/__pycache__/__init__.cpython-314.pyc.130201840459136` [vs]
- `/usr/lib/python3.14/re/__pycache__/_casefix.cpython-314.pyc.130201840903968` [vs]
- `/usr/lib/python3.14/re/__pycache__/_compiler.cpython-314.pyc.130201840900160` [vs]
- `/usr/lib/python3.14/re/__pycache__/_constants.cpython-314.pyc.130201840904080` [vs]
- `/usr/lib/python3.14/re/__pycache__/_parser.cpython-314.pyc.130201840900496` [vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/logger.cpython-314.pyc.136315138395952` [broadcom]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so.1` [broadcom,vs]
- `/usr/pyvenv.cfg` [broadcom,vs]
- `/usr/share/coreutils/locales/cat/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/chmod/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/echo/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/env/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/ls/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/mkdir/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/sleep/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/tail/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/touch/en-US.ftl` [broadcom,vs]
- `/usr/share/locale/locale.alias` [broadcom,vs]
- `/var/lib/crypto-config/profiles/current/gnutls.conf` [broadcom,vs]
- `/var/lib/docker/overlay2/553a19d355dd40da4a21677fa2ffd0b7418d5da008fb568ac6e9a254e3428eb8/merged` [vs]
- `/var/lib/docker/overlay2/a4e7299a617085734815e5bc51faea6bd5ae8abc121b75a2e899b0927f1a7478/merged` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1001979034~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1056337284~` [vs]
- `/var/lib/pebble/default/.pebble.state.1117217408~` [vs]
- `/var/lib/pebble/default/.pebble.state.1125494320~` [vs]
- `/var/lib/pebble/default/.pebble.state.1128883633~` [vs]
- `/var/lib/pebble/default/.pebble.state.1175214486~` [vs]
- `/var/lib/pebble/default/.pebble.state.1259009699~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1271228260~` [vs]
- `/var/lib/pebble/default/.pebble.state.1297403279~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1331589229~` [vs]
- `/var/lib/pebble/default/.pebble.state.1358698456~` [vs]
- `/var/lib/pebble/default/.pebble.state.1362742878~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.14001261~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1415371770~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1430800995~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1457189322~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1473734732~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.147666541~` [vs]
- `/var/lib/pebble/default/.pebble.state.149280667~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1502048979~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1521946139~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1525007079~` [vs]
- `/var/lib/pebble/default/.pebble.state.1561431248~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1585520095~` [vs]
- `/var/lib/pebble/default/.pebble.state.1585916793~` [vs]
- `/var/lib/pebble/default/.pebble.state.1611504087~` [vs]
- `/var/lib/pebble/default/.pebble.state.1617537118~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1646151367~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1690671212~` [vs]
- `/var/lib/pebble/default/.pebble.state.1731843164~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.17649301~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1790693088~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1801197121~` [vs]
- `/var/lib/pebble/default/.pebble.state.1836185563~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1899703389~` [vs]
- `/var/lib/pebble/default/.pebble.state.195054178~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1955534108~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2007886105~` [vs]
- `/var/lib/pebble/default/.pebble.state.20426174~` [vs]
- `/var/lib/pebble/default/.pebble.state.2109271401~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2117414096~` [vs]
- `/var/lib/pebble/default/.pebble.state.2119060847~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2127570857~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2133538429~` [vs]
- `/var/lib/pebble/default/.pebble.state.2136771097~` [vs]
- `/var/lib/pebble/default/.pebble.state.2143767969~` [vs]
- `/var/lib/pebble/default/.pebble.state.2170896146~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2172195428~` [vs]
- `/var/lib/pebble/default/.pebble.state.2174699152~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2182382177~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2216006639~` [vs]
- `/var/lib/pebble/default/.pebble.state.2254996905~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2279341024~` [vs]
- `/var/lib/pebble/default/.pebble.state.2280507020~` [vs]
- `/var/lib/pebble/default/.pebble.state.2293488463~` [vs]
- `/var/lib/pebble/default/.pebble.state.2323124663~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2369072682~` [vs]
- `/var/lib/pebble/default/.pebble.state.2379514452~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.242758566~` [vs]
- `/var/lib/pebble/default/.pebble.state.2491048488~` [vs]
- `/var/lib/pebble/default/.pebble.state.2535823429~` [vs]
- `/var/lib/pebble/default/.pebble.state.2550578116~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2562004283~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2577226270~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2579748519~` [vs]
- `/var/lib/pebble/default/.pebble.state.2580855813~` [vs]
- `/var/lib/pebble/default/.pebble.state.2638140339~` [vs]
- `/var/lib/pebble/default/.pebble.state.2644493475~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2658267187~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2686470885~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2715592440~` [vs]
- `/var/lib/pebble/default/.pebble.state.2725899008~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.278569118~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2803531823~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2812240576~` [vs]
- `/var/lib/pebble/default/.pebble.state.2834744716~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2861028567~` [vs]
- `/var/lib/pebble/default/.pebble.state.2867693983~` [vs]
- `/var/lib/pebble/default/.pebble.state.2983590972~` [vs]
- `/var/lib/pebble/default/.pebble.state.3051272868~` [vs]
- `/var/lib/pebble/default/.pebble.state.3062587297~` [vs]
- `/var/lib/pebble/default/.pebble.state.3065372388~` [vs]
- `/var/lib/pebble/default/.pebble.state.3079335132~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3107456722~` [vs]
- `/var/lib/pebble/default/.pebble.state.3110328863~` [vs]
- `/var/lib/pebble/default/.pebble.state.3117282092~` [vs]
- `/var/lib/pebble/default/.pebble.state.31211757~` [vs]
- `/var/lib/pebble/default/.pebble.state.3141514496~` [vs]
- `/var/lib/pebble/default/.pebble.state.3150014294~` [vs]
- `/var/lib/pebble/default/.pebble.state.3159462895~` [vs]
- `/var/lib/pebble/default/.pebble.state.3159553747~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3186749399~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3207384045~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3209172837~` [vs]
- `/var/lib/pebble/default/.pebble.state.3210646010~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3216936511~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3222716451~` [vs]
- `/var/lib/pebble/default/.pebble.state.3273030328~` [vs]
- `/var/lib/pebble/default/.pebble.state.3288337047~` [vs]
- `/var/lib/pebble/default/.pebble.state.3309263816~` [vs]
- `/var/lib/pebble/default/.pebble.state.331757138~` [vs]
- `/var/lib/pebble/default/.pebble.state.3319020206~` [vs]
- `/var/lib/pebble/default/.pebble.state.3347091946~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3443026008~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3482610515~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3508504616~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3529297426~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3556610185~` [vs]
- `/var/lib/pebble/default/.pebble.state.3600707320~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.363668001~` [vs]
- `/var/lib/pebble/default/.pebble.state.3651663187~` [vs]
- `/var/lib/pebble/default/.pebble.state.3658269530~` [vs]
- `/var/lib/pebble/default/.pebble.state.369748510~` [vs]
- `/var/lib/pebble/default/.pebble.state.3739069675~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3759165592~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.377189633~` [vs]
- `/var/lib/pebble/default/.pebble.state.3784017979~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.39437137~` [vs]
- `/var/lib/pebble/default/.pebble.state.3990370266~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4011899962~` [vs]
- `/var/lib/pebble/default/.pebble.state.4012868213~` [vs]
- `/var/lib/pebble/default/.pebble.state.4037578257~` [vs]
- `/var/lib/pebble/default/.pebble.state.4055218950~` [vs]
- `/var/lib/pebble/default/.pebble.state.407955691~` [vs]
- `/var/lib/pebble/default/.pebble.state.4086002206~` [vs]
- `/var/lib/pebble/default/.pebble.state.4122145082~` [vs]
- `/var/lib/pebble/default/.pebble.state.414813282~` [vs]
- `/var/lib/pebble/default/.pebble.state.4217139216~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4242041337~` [vs]
- `/var/lib/pebble/default/.pebble.state.4252532539~` [vs]
- `/var/lib/pebble/default/.pebble.state.4253494858~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4292856173~` [vs]
- `/var/lib/pebble/default/.pebble.state.444692548~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.446949809~` [vs]
- `/var/lib/pebble/default/.pebble.state.47096306~` [vs]
- `/var/lib/pebble/default/.pebble.state.487812332~` [vs]
- `/var/lib/pebble/default/.pebble.state.509021535~` [vs]
- `/var/lib/pebble/default/.pebble.state.511421124~` [vs]
- `/var/lib/pebble/default/.pebble.state.558123622~` [vs]
- `/var/lib/pebble/default/.pebble.state.564346518~` [vs]
- `/var/lib/pebble/default/.pebble.state.581873336~` [vs]
- `/var/lib/pebble/default/.pebble.state.584578188~` [vs]
- `/var/lib/pebble/default/.pebble.state.667746949~` [vs]
- `/var/lib/pebble/default/.pebble.state.675008734~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.688331562~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.694638361~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.69606235~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.701605369~` [vs]
- `/var/lib/pebble/default/.pebble.state.703109450~` [vs]
- `/var/lib/pebble/default/.pebble.state.720363504~` [vs]
- `/var/lib/pebble/default/.pebble.state.778346499~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.806728126~` [vs]
- `/var/lib/pebble/default/.pebble.state.810471535~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.811306186~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.830978589~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.920363526~` [vs]
- `/var/lib/pebble/default/.pebble.state.920661442~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.95250137~` [vs]
- `/var/lib/pebble/default/.pebble.state.964598155~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.972309566~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.98955335~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.993838437~` [vs]

## Missing libraries (NEEDED but not found in rootfs)


## Diff against /home/yan.jiang@canonical.com/repos/sonic-buildimage/dockers/docker-sysmgr/rockcraft.yaml

Unused (in recipe, no evidence): 

Used but not in recipe (came in as Depends): base-files, bash, coreutils-from-uutils, gnu-coreutils, grep, libacl1, libattr1, libblkid1, libboost-serialization1.83.0, libbsd0, libc-bin, libc6, libcom-err2, libdbus-1-3, libdbus-c++-1-0v5, libestr0, libexpat1, libfastjson4, libffi8, libgcc-s1, libgmp10, libgnutls30t64, libgssapi-krb5-2, libhiredis1.1.0, libhogweed6t64, libidn2-0, libk5crypto3, libkeyutils1, libkrb5-3, libkrb5support0, libmd0, libmount1, libnettle8t64, libnl-3-200, libnl-nf-3-200, libnl-route-3-200, libnorm1t64, libp11-kit0, libpcre2-8-0, libpgm-5.3-0t64, libproc2-0, libprotobuf32t64, libpython3.14, libpython3.14-minimal, librelp0, libselinux1, libsodium23, libssl3t64, libstdc++6, libsystemd0, libtasn1-6, libtinfo6, libunistring5, libuuid1, libxxhash0, libzmq5, libzstd1, mount, procps, python3-minimal, python3.14-minimal, rsyslog, rsyslog-relp, rust-coreutils, sysvinit-utils, util-linux, zlib1g
