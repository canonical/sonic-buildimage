# Real dependencies: traces/vs/sflow/rootfs-pruned.tar

| package | evidence (count, sample) | platforms | covering slices |
|---|---|---|---|
| base-files | 1: trace /etc/host.conf | broadcom,vs | base-files_release-info |
| bash | 1: trace /usr/bin/bash | broadcom,vs | bash_bins |
| coreutils-from-uutils | 15: trace /bin/cat; trace /bin/head; trace /bin/rm | broadcom,vs | NO-SDF |
| dash | 3: trace /bin/sh; trace /usr/bin/dash; trace /usr/bin/sh | broadcom,vs | dash_bins |
| debianutils | 2: trace /bin/run-parts; trace /usr/bin/run-parts | broadcom,vs | debianutils_run-parts |
| dmidecode | 1: trace /usr/sbin/dmidecode | broadcom,vs | dmidecode_bins |
| dpkg | 2: trace /sbin/start-stop-daemon; trace /usr/sbin/start-stop-daemon | broadcom,vs | dpkg_start-stop-daemon |
| gnu-coreutils | 2: trace /usr/bin/gnucp; trace /usr/bin/gnurm | broadcom,vs | gnu-coreutils_cp-bin gnu-coreutils_rm-bin |
| grep | 4: trace /bin/egrep; trace /bin/grep; trace /usr/bin/egrep | broadcom,vs | grep_bins grep_deprecated |
| init-system-helpers | 1: trace /usr/sbin/service | broadcom,vs | init-system-helpers_service |
| libacl1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1.1.2302 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libacl.so.1 | broadcom,static,vs | libacl1_libs |
| libattr1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1.1.2502 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libattr.so.1 | broadcom,static,vs | libattr1_libs |
| libblkid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0,/usr/sbin/blkid; ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1.1.0 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0,/usr/sbin/blkid; trace /usr/lib/x86_64-linux-gnu/libblkid.so.1 | broadcom,static,vs | libblkid1_libs |
| libboost-serialization1.83.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0; trace /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 | broadcom,static,vs | libboost-serialization1.83.0_libs |
| libbsd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /usr/lib/x86_64-linux-gnu/libbsd.so.0 | broadcom,static,vs | libbsd0_libs |
| libc-bin | 1: trace /usr/lib/locale/C.utf8/LC_CTYPE | broadcom,vs | libc-bin_locale |
| libc6 | 9: ELF-needed /lib64/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libc.so.6 by /etc/hsflowd/modules/mod_dnssd.so,/etc/hsflowd/modules/mod_docker.so | broadcom,static,vs | libc6_gconv libc6_iconv-config libc6_libs |
| libcom-err2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /usr/lib/x86_64-linux-gnu/libcom_err.so.2 | broadcom,static,vs | libcom-err2_libs |
| libestr0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0 by /usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0.0.0 by /usr/sbin/rsyslogd; trace /lib/x86_64-linux-gnu/libestr.so.0 | broadcom,static,vs | libestr0_libs |
| libexpat1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0; ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1.11.2 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0; trace /lib/x86_64-linux-gnu/libexpat.so.1 | broadcom,static,vs | libexpat1_libs |
| libfastjson4 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libfastjson.so.4 by /usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libfastjson.so.4.3.0 by /usr/sbin/rsyslogd; trace /lib/x86_64-linux-gnu/libfastjson.so.4 | broadcom,static,vs | libfastjson4_libs |
| libffi8 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libffi.so.8 by /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8; ELF-needed /usr/lib/x86_64-linux-gnu/libffi.so.8.2.0 by /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8; trace /lib/x86_64-linux-gnu/libffi.so.8 | broadcom,static,vs | libffi8_libs |
| libgcc-s1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libgcc_s.so.1 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; trace /usr/lib/x86_64-linux-gnu/libgcc_s.so.1 | broadcom,static,vs | libgcc-s1_libs |
| libgmp10 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libgmp.so.10 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; ELF-needed /usr/lib/x86_64-linux-gnu/libgmp.so.10.5.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; trace /usr/lib/x86_64-linux-gnu/libgmp.so.10 | broadcom,static,vs | libgmp10_libs |
| libgnutls30t64 | 5: ELF-needed /usr/lib/x86_64-linux-gnu/libgnutls.so.30 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; ELF-needed /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; trace /etc/gnutls/config | broadcom,static,vs | libgnutls30t64_libs |
| libgssapi-krb5-2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libgssapi_krb5.so.2 | broadcom,static,vs | libgssapi-krb5-2_libs |
| libhiredis1.1.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libhiredis.so.1.1.0 by /etc/hsflowd/modules/mod_sonic.so,/usr/bin/buffermgrd; trace /lib/x86_64-linux-gnu/libhiredis.so.1.1.0; trace /usr/lib/x86_64-linux-gnu/libhiredis.so.1.1.0 | broadcom,static,vs | libhiredis1.1.0_libs |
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
| libnl-nf-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libnl-nf-3.so.200 | broadcom,static,vs | libnl-nf-3-200_libs |
| libnl-route-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200.26.0 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; trace /lib/x86_64-linux-gnu/libnl-route-3.so.200 | broadcom,static,vs | libnl-route-3-200_libs |
| libnorm1t64 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libnorm.so.1 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libnorm.so.1; trace /usr/lib/x86_64-linux-gnu/libnorm.so.1 | broadcom,static,vs | libnorm1t64_libs |
| libp11-kit0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libp11-kit.so.0 | broadcom,static,vs | libp11-kit0_libs |
| libpcre2-8-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0.14.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; trace /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 | broadcom,static,vs | libpcre2-8-0_libs |
| libpgm-5.3-0t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0.0.128 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libpgm-5.3.so.0 | broadcom,static,vs | libpgm-5.3-0t64_libs |
| libproc2-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0 by /usr/bin/pgrep,/usr/bin/ps; ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0.0.2 by /usr/bin/pgrep,/usr/bin/ps; trace /usr/lib/x86_64-linux-gnu/libproc2.so.0 | broadcom,static,vs | libproc2-0_libs |
| libpython3.14 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0 by /usr/lib/python3/dist-packages/swsscommon/_swsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libpython3.14.so.1.0; trace /usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0 | broadcom,static,vs | libpython3.14_libs |
| libpython3.14-minimal | 43: trace /usr/lib/python3.14/_colorize.py; trace /usr/lib/python3.14/_opcode_metadata.py; trace /usr/lib/python3.14/_py_warnings.py | broadcom,vs | libpython3.14-minimal_libs |
| librelp0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; trace /lib/x86_64-linux-gnu/librelp.so.0 | broadcom,static,vs | librelp0_libs |
| libselinux1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libselinux.so.1 by /usr/bin/gnucp,/usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libselinux.so.1 | broadcom,static,vs | libselinux1_libs |
| libsodium23 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23.3.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libsodium.so.23 | broadcom,static,vs | libsodium23_libs |
| libssl3t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcrypto.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1,/usr/lib/x86_64-linux-gnu/libssl.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libssl.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; trace /usr/lib/x86_64-linux-gnu/libcrypto.so.3 | broadcom,static,vs | libssl3t64_libs |
| libstdc++6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6.0.35 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; trace /usr/lib/x86_64-linux-gnu/libstdc++.so.6 | broadcom,static,vs | libstdc++6_libs |
| libsystemd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/basename; ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0.42.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/basename; trace /usr/lib/x86_64-linux-gnu/libsystemd.so.0 | broadcom,static,vs | libsystemd0_libs |
| libtasn1-6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6.6.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libtasn1.so.6 | broadcom,static,vs | libtasn1-6_libs |
| libtinfo6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6 by /usr/bin/bash,/usr/bin/more; ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6.6 by /usr/bin/bash,/usr/bin/more; trace /usr/lib/x86_64-linux-gnu/libtinfo.so.6 | broadcom,static,vs | libtinfo6_libs |
| libunistring5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5.2.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; trace /lib/x86_64-linux-gnu/libunistring.so.5 | broadcom,static,vs | libunistring5_libs |
| libuuid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1.3.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; trace /usr/lib/x86_64-linux-gnu/libuuid.so.1 | broadcom,static,vs | libuuid1_libs |
| libxxhash0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0.8.3 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; trace /usr/lib/x86_64-linux-gnu/libxxhash.so.0 | broadcom,static,vs | libxxhash0_libs |
| libzmq5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libzmq.so.5 | broadcom,static,vs | libzmq5_libs |
| libzstd1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1.5.7 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; trace /usr/lib/x86_64-linux-gnu/libzstd.so.1 | broadcom,static,vs | libzstd1_libs |
| mawk | 1: trace /usr/bin/mawk | broadcom,vs | mawk_bins |
| mount | 1: trace /usr/bin/mount | broadcom,vs | mount_bins |
| procps | 2: trace /usr/bin/pgrep; trace /usr/bin/ps | broadcom,vs | procps_bins procps_ps-bin |
| python3-minimal | 1: trace /usr/bin/python3 | broadcom,vs | python3-minimal_python3 |
| python3.14-minimal | 1: trace /usr/bin/python3.14 | broadcom,vs | python3.14-minimal_bins |
| rsyslog | 4: trace /etc/rsyslog.conf; trace /usr/lib/x86_64-linux-gnu/rsyslog/imuxsock.so; trace /usr/lib/x86_64-linux-gnu/rsyslog/lmnet.so | broadcom,vs | rsyslog_bins rsyslog_config rsyslog_modules |
| rsyslog-relp | 1: trace /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so | broadcom,vs | rsyslog-relp_modules |
| rust-coreutils | 12: trace /usr/lib/cargo/bin/coreutils/basename; trace /usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/cargo/bin/coreutils/chmod | broadcom,vs | NO-SDF |
| sysvinit-utils | 10: trace /lib/init/vars.sh; trace /lib/lsb/init-functions; trace /lib/lsb/init-functions.d/00-verbose | broadcom,vs | sysvinit-utils_bins sysvinit-utils_config sysvinit-utils_scripts |
| util-linux | 3: trace /sbin/blkid; trace /usr/bin/logger; trace /usr/sbin/blkid | broadcom,vs | util-linux_block-devices util-linux_logger |
| zlib1g | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libz.so.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libcrypto.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libz.so.1.3.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libcrypto.so.3; trace /usr/lib/x86_64-linux-gnu/libz.so.1 | broadcom,static,vs | zlib1g_libs |

## Used paths no slice covers (they would be missing from a chiselled rock)

- `/etc/gnutls/config` (libgnutls30t64)

## Non-archive files used (self-built debs, wheels, generated)

- `/`  [broadcom,vs]
- `/bin/awk`  [broadcom,vs]
- `/etc/group`  [broadcom,vs]
- `/etc/hostname`  [broadcom,vs]
- `/etc/hosts`  [broadcom,vs]
- `/etc/hsflowd.auto`  [broadcom,vs]
- `/etc/hsflowd.conf`  [broadcom,vs]
- `/etc/hsflowd/modules/mod_dropmon.so`  [broadcom,vs]
- `/etc/hsflowd/modules/mod_psample.so`  [broadcom,vs]
- `/etc/hsflowd/modules/mod_sonic.so`  [broadcom,vs]
- `/etc/init.d/hsflowd`  [broadcom,vs]
- `/etc/ld.so.cache`  [broadcom,vs]
- `/etc/localtime`  [broadcom,vs]
- `/etc/nsswitch.conf`  [broadcom,vs]
- `/etc/passwd`  [broadcom,vs]
- `/etc/resolv.conf`  [broadcom,vs]
- `/etc/rsyslog.d`  [broadcom,vs]
- `/etc/supervisor/critical_processes`  [vs]
- `/lib/lsb/init-functions.d`  [broadcom,vs]
- `/lib/x86_64-linux-gnu/libswsscommon.so.0`  [broadcom,vs]
- `/lib/x86_64-linux-gnu/libyang.so.3`  [broadcom,vs]
- `/run/hsflowd.pid`  [broadcom,vs]
- `/run/redis/sonic-db/database_config.json`  [broadcom,vs]
- `/usr/bin`  [broadcom,vs]
- `/usr/bin/pebble`  [broadcom,vs]
- `/usr/bin/port_index_mapper.py`  [broadcom,vs]
- `/usr/bin/sflowmgrd`  [broadcom,vs]
- `/usr/bin/start.sh`  [broadcom,vs]
- `/usr/bin/supervisor-proc-exit-listener-rs`  [vs]
- `/usr/lib/lsb/init-functions.d`  [broadcom,vs]
- `/usr/lib/python3.14`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/_colorize.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/_opcode_metadata.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/_py_warnings.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/_weakrefset.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/annotationlib.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/ast.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/contextlib.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/copy.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/copyreg.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/dataclasses.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/dis.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/enum.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/fnmatch.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/functools.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/glob.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/inspect.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/keyword.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/linecache.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/opcode.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/operator.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/reprlib.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/signal.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/socket.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/textwrap.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/token.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/tokenize.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/traceback.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/types.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/warnings.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/weakref.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/collections/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/encodings`  [broadcom,vs]
- `/usr/lib/python3.14/encodings/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/encodings/__pycache__/aliases.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/encodings/__pycache__/utf_8.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/importlib/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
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
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/port_util.cpython-314.pyc` (wheel) [broadcom,vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/logger.py` (wheel) [broadcom,vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/port_util.py` (wheel) [broadcom,vs]
- `/usr/lib/python3/dist-packages`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/__init__.py`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/__pycache__/swsscommon.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/_swsscommon.so`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/_swsscommon.so.0.0.0`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/swsscommon.py`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libyang.so.3.9.14`  [broadcom,vs]
- `/usr/sbin/hsflowd`  [broadcom,vs]
- `/usr/share/sonic/templates/syslog-layer.yaml`  [broadcom,vs]
- `/usr/share/swss/producer_state_table_apply_view.lua`  [broadcom,vs]
- `/var/lib/pebble/default`  [broadcom,vs]
- `/var/lib/pebble/default/.pebble.state`  [broadcom,vs]
- `/var/lib/pebble/default/layers`  [broadcom,vs]
- `/var/lib/pebble/default/layers/001-rockcraft-docker-sflow.yaml`  [broadcom,vs]
- `/var/log/hsflowd.crash`  [broadcom,vs]
- `/var/run/hsflowd.pid`  [broadcom,vs]
- `/var/run/redis/sonic-db/database_config.json`  [broadcom,vs]

## Traced but absent from this rootfs (failed probes, or build differences: review)

- `/devfs` [broadcom,vs]
- `/devices` [broadcom,vs]
- `/etc/blkid.conf` [broadcom,vs]
- `/etc/libnl/classid` [broadcom,vs]
- `/etc/supervisor/watchdog_processes` [vs]
- `/lib/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/lib/libnuma.so` [broadcom,vs]
- `/lib/libnuma.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libestr.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libexpat.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libhiredis.so.1.1.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libswsscommon.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libestr.so.0` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libexpat.so.1` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libhiredis.so.1.1.0` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libswsscommon.so.0` [vs]
- `/lib/x86_64-linux-gnu/libnuma.so` [broadcom,vs]
- `/lib/x86_64-linux-gnu/libnuma.so.1` [broadcom,vs]
- `/root/.config/pebble/cli.json` [broadcom,vs]
- `/run/blkid/blkid.tab` [broadcom,vs]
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
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so.1` [broadcom,vs]
- `/usr/pyvenv.cfg` [broadcom,vs]
- `/usr/share/coreutils/locales/basename/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/cat/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/chmod/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/cut/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/env/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/head/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/ls/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/sleep/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/tail/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/touch/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/tr/en-US.ftl` [broadcom,vs]
- `/usr/share/locale/locale.alias` [broadcom,vs]
- `/var/lib/crypto-config/profiles/current/gnutls.conf` [broadcom,vs]
- `/var/lib/docker/overlay2/06e6a3390f4d40cfd6753d2d3a48d6baaa3e3cc81cbd30b66b24fd5aee7c8a6b/merged` [broadcom]
- `/var/lib/docker/overlay2/a7454abccea702760b96617c16478b0b777b9d80d0e091a774be3beb93d624ee/merged` [vs]
- `/var/lib/pebble/default/.pebble.state.1008649641~` [vs]
- `/var/lib/pebble/default/.pebble.state.1021777038~` [vs]
- `/var/lib/pebble/default/.pebble.state.1029476263~` [vs]
- `/var/lib/pebble/default/.pebble.state.1057012742~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1068557159~` [vs]
- `/var/lib/pebble/default/.pebble.state.1091154796~` [vs]
- `/var/lib/pebble/default/.pebble.state.1120338942~` [vs]
- `/var/lib/pebble/default/.pebble.state.1150724237~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1156317168~` [vs]
- `/var/lib/pebble/default/.pebble.state.1157184970~` [vs]
- `/var/lib/pebble/default/.pebble.state.1203885725~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1219829110~` [vs]
- `/var/lib/pebble/default/.pebble.state.1238222539~` [vs]
- `/var/lib/pebble/default/.pebble.state.1256407332~` [vs]
- `/var/lib/pebble/default/.pebble.state.1261354457~` [vs]
- `/var/lib/pebble/default/.pebble.state.1314945610~` [vs]
- `/var/lib/pebble/default/.pebble.state.1328038370~` [vs]
- `/var/lib/pebble/default/.pebble.state.1350827950~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1351623804~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1374035365~` [vs]
- `/var/lib/pebble/default/.pebble.state.1420748061~` [vs]
- `/var/lib/pebble/default/.pebble.state.1478627732~` [vs]
- `/var/lib/pebble/default/.pebble.state.1493693573~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1523681923~` [vs]
- `/var/lib/pebble/default/.pebble.state.1548448527~` [vs]
- `/var/lib/pebble/default/.pebble.state.1549565024~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1631621221~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1640529295~` [vs]
- `/var/lib/pebble/default/.pebble.state.1654191427~` [vs]
- `/var/lib/pebble/default/.pebble.state.1661174882~` [vs]
- `/var/lib/pebble/default/.pebble.state.1707696719~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1711220353~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1795566824~` [vs]
- `/var/lib/pebble/default/.pebble.state.1815957468~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.185607045~` [vs]
- `/var/lib/pebble/default/.pebble.state.1923539805~` [vs]
- `/var/lib/pebble/default/.pebble.state.2009789482~` [vs]
- `/var/lib/pebble/default/.pebble.state.2016401638~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2017214469~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2017784533~` [vs]
- `/var/lib/pebble/default/.pebble.state.2023503236~` [vs]
- `/var/lib/pebble/default/.pebble.state.2102989743~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2121761390~` [vs]
- `/var/lib/pebble/default/.pebble.state.2137479743~` [vs]
- `/var/lib/pebble/default/.pebble.state.2143463917~` [vs]
- `/var/lib/pebble/default/.pebble.state.2171813810~` [vs]
- `/var/lib/pebble/default/.pebble.state.2202292634~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2205817478~` [vs]
- `/var/lib/pebble/default/.pebble.state.2221981550~` [vs]
- `/var/lib/pebble/default/.pebble.state.2297442994~` [vs]
- `/var/lib/pebble/default/.pebble.state.2319015237~` [vs]
- `/var/lib/pebble/default/.pebble.state.2330748142~` [vs]
- `/var/lib/pebble/default/.pebble.state.2364477098~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2367032372~` [vs]
- `/var/lib/pebble/default/.pebble.state.2389527872~` [vs]
- `/var/lib/pebble/default/.pebble.state.2417005553~` [vs]
- `/var/lib/pebble/default/.pebble.state.2425987843~` [vs]
- `/var/lib/pebble/default/.pebble.state.2467810365~` [vs]
- `/var/lib/pebble/default/.pebble.state.2496986336~` [vs]
- `/var/lib/pebble/default/.pebble.state.250060690~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2528545409~` [vs]
- `/var/lib/pebble/default/.pebble.state.2530706366~` [vs]
- `/var/lib/pebble/default/.pebble.state.2618419675~` [vs]
- `/var/lib/pebble/default/.pebble.state.261907375~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2646925813~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.266824364~` [vs]
- `/var/lib/pebble/default/.pebble.state.2722118512~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2742090216~` [vs]
- `/var/lib/pebble/default/.pebble.state.2767905758~` [vs]
- `/var/lib/pebble/default/.pebble.state.2771188367~` [vs]
- `/var/lib/pebble/default/.pebble.state.2799295920~` [vs]
- `/var/lib/pebble/default/.pebble.state.2837475294~` [vs]
- `/var/lib/pebble/default/.pebble.state.2846137940~` [vs]
- `/var/lib/pebble/default/.pebble.state.2867788503~` [vs]
- `/var/lib/pebble/default/.pebble.state.2945149966~` [vs]
- `/var/lib/pebble/default/.pebble.state.3009662456~` [vs]
- `/var/lib/pebble/default/.pebble.state.311120626~` [vs]
- `/var/lib/pebble/default/.pebble.state.3117072898~` [vs]
- `/var/lib/pebble/default/.pebble.state.3190140195~` [vs]
- `/var/lib/pebble/default/.pebble.state.3208038202~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3219626865~` [vs]
- `/var/lib/pebble/default/.pebble.state.3240298029~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3255863463~` [vs]
- `/var/lib/pebble/default/.pebble.state.3257769091~` [vs]
- `/var/lib/pebble/default/.pebble.state.3266829406~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3269810030~` [vs]
- `/var/lib/pebble/default/.pebble.state.3277319751~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3288370552~` [vs]
- `/var/lib/pebble/default/.pebble.state.3336910496~` [vs]
- `/var/lib/pebble/default/.pebble.state.3365694836~` [vs]
- `/var/lib/pebble/default/.pebble.state.3403912402~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.341065698~` [vs]
- `/var/lib/pebble/default/.pebble.state.3419254629~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3421192751~` [vs]
- `/var/lib/pebble/default/.pebble.state.3421971338~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3449697534~` [vs]
- `/var/lib/pebble/default/.pebble.state.3479620859~` [vs]
- `/var/lib/pebble/default/.pebble.state.3485629569~` [vs]
- `/var/lib/pebble/default/.pebble.state.3494488454~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3497675669~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3526433254~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3555286327~` [vs]
- `/var/lib/pebble/default/.pebble.state.3564919357~` [vs]
- `/var/lib/pebble/default/.pebble.state.3565547379~` [vs]
- `/var/lib/pebble/default/.pebble.state.3568004263~` [vs]
- `/var/lib/pebble/default/.pebble.state.361007076~` [vs]
- `/var/lib/pebble/default/.pebble.state.3628124561~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3655749051~` [vs]
- `/var/lib/pebble/default/.pebble.state.3662901631~` [vs]
- `/var/lib/pebble/default/.pebble.state.3666957165~` [vs]
- `/var/lib/pebble/default/.pebble.state.3673027168~` [vs]
- `/var/lib/pebble/default/.pebble.state.3711796659~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.37144603~` [vs]
- `/var/lib/pebble/default/.pebble.state.3767824989~` [vs]
- `/var/lib/pebble/default/.pebble.state.3817858374~` [vs]
- `/var/lib/pebble/default/.pebble.state.3856089018~` [vs]
- `/var/lib/pebble/default/.pebble.state.3884020225~` [vs]
- `/var/lib/pebble/default/.pebble.state.3891874026~` [vs]
- `/var/lib/pebble/default/.pebble.state.3902890192~` [vs]
- `/var/lib/pebble/default/.pebble.state.3976204619~` [vs]
- `/var/lib/pebble/default/.pebble.state.4026839794~` [vs]
- `/var/lib/pebble/default/.pebble.state.4049709927~` [vs]
- `/var/lib/pebble/default/.pebble.state.4064965290~` [vs]
- `/var/lib/pebble/default/.pebble.state.4085105728~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4169999421~` [vs]
- `/var/lib/pebble/default/.pebble.state.417670893~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4192120330~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4201507374~` [vs]
- `/var/lib/pebble/default/.pebble.state.4217267959~` [vs]
- `/var/lib/pebble/default/.pebble.state.4243337226~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4256951591~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4267179657~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4271798866~` [vs]
- `/var/lib/pebble/default/.pebble.state.4271909029~` [vs]
- `/var/lib/pebble/default/.pebble.state.523718894~` [vs]
- `/var/lib/pebble/default/.pebble.state.547459401~` [vs]
- `/var/lib/pebble/default/.pebble.state.605951568~` [vs]
- `/var/lib/pebble/default/.pebble.state.615163955~` [vs]
- `/var/lib/pebble/default/.pebble.state.646415854~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.664832233~` [vs]
- `/var/lib/pebble/default/.pebble.state.666690031~` [vs]
- `/var/lib/pebble/default/.pebble.state.674972193~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.713067198~` [vs]
- `/var/lib/pebble/default/.pebble.state.731294564~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.73630859~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.743439185~` [vs]
- `/var/lib/pebble/default/.pebble.state.775488284~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.78924387~` [vs]
- `/var/lib/pebble/default/.pebble.state.840611027~` [vs]
- `/var/lib/pebble/default/.pebble.state.869866226~` [vs]
- `/var/lib/pebble/default/.pebble.state.905395723~` [vs]
- `/var/lib/pebble/default/.pebble.state.906697591~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.927641231~` [vs]
- `/var/lib/pebble/default/.pebble.state.97109890~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.982174573~` [vs]

## Missing libraries (NEEDED but not found in rootfs)

- `?libteam.so.5 (needed by /usr/bin/teamsyncd)`
- `?libteamdctl.so.0 (needed by /usr/bin/teamsyncd, /usr/bin/tlm_teamd)`

## Diff against /home/yan.jiang@canonical.com/repos/sonic-buildimage/dockers/docker-sflow/rockcraft.yaml

Unused (in recipe, no evidence): iproute2, iputils-ping, jq, libdaemon0, libdbus-1-3, libnl-cli-3-200, libprotobuf32t64, libwrap0, net-tools, python3, python3-cffi-backend, python3-redis, python3-venv, python3-yaml, redis-tools

Used but not in recipe (came in as Depends): base-files, bash, coreutils-from-uutils, dash, debianutils, dpkg, gnu-coreutils, grep, init-system-helpers, libacl1, libattr1, libblkid1, libbsd0, libc-bin, libc6, libcom-err2, libestr0, libexpat1, libfastjson4, libffi8, libgcc-s1, libgmp10, libgnutls30t64, libgssapi-krb5-2, libhogweed6t64, libidn2-0, libk5crypto3, libkeyutils1, libkrb5-3, libkrb5support0, libmd0, libmount1, libnettle8t64, libnl-3-200, libnl-nf-3-200, libnl-route-3-200, libnorm1t64, libp11-kit0, libpcre2-8-0, libpgm-5.3-0t64, libproc2-0, libpython3.14-minimal, librelp0, libselinux1, libsodium23, libssl3t64, libstdc++6, libsystemd0, libtasn1-6, libtinfo6, libunistring5, libuuid1, libzstd1, mawk, mount, procps, python3-minimal, python3.14-minimal, rust-coreutils, sysvinit-utils, util-linux, zlib1g
