# Real dependencies: traces/vs/teamd/rootfs-pruned.tar

| package | evidence (count, sample) | platforms | covering slices |
|---|---|---|---|
| base-files | 1: trace /etc/host.conf | broadcom,vs | base-files_release-info |
| bash | 1: trace /usr/bin/bash | broadcom,vs | bash_bins |
| coreutils-from-uutils | 11: trace /usr/bin/cat; trace /usr/bin/chmod; trace /usr/bin/cp | broadcom,vs | NO-SDF |
| dash | 2: trace /bin/sh; trace /usr/bin/dash | broadcom | dash_bins |
| gnu-coreutils | 2: trace /usr/bin/gnucp; trace /usr/bin/gnurm | broadcom,vs | gnu-coreutils_cp-bin gnu-coreutils_rm-bin |
| grep | 1: trace /usr/bin/grep | broadcom,vs | grep_bins |
| iproute2 | 3: trace /sbin/ip; trace /usr/bin/ip; trace /usr/share/iproute2/group | broadcom | iproute2_config iproute2_ip-bin |
| libacl1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1.1.2302 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libacl.so.1 | broadcom,static,vs | libacl1_libs |
| libattr1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1.1.2502 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libattr.so.1 | broadcom,static,vs | libattr1_libs |
| libblkid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1.1.0 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; trace /usr/lib/x86_64-linux-gnu/libblkid.so.1 | broadcom,static,vs | libblkid1_libs |
| libboost-serialization1.83.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0; trace /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 | broadcom,static,vs | libboost-serialization1.83.0_libs |
| libbpf1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libbpf.so.1 by /usr/bin/ip; ELF-needed /usr/lib/x86_64-linux-gnu/libbpf.so.1.6.3 by /usr/bin/ip; trace /lib/x86_64-linux-gnu/libbpf.so.1 | broadcom,static | libbpf1_libs |
| libbsd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /usr/lib/x86_64-linux-gnu/libbsd.so.0 | broadcom,static,vs | libbsd0_libs |
| libc-bin | 1: trace /usr/lib/locale/C.utf8/LC_CTYPE | broadcom,vs | libc-bin_locale |
| libc6 | 9: ELF-needed /lib64/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libc.so.6 by /usr/bin/bash,/usr/bin/buffermgrd | broadcom,static,vs | libc6_gconv libc6_iconv-config libc6_libs |
| libcap2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcap.so.2 by /usr/bin/ip; ELF-needed /usr/lib/x86_64-linux-gnu/libcap.so.2.75 by /usr/bin/ip; trace /lib/x86_64-linux-gnu/libcap.so.2 | broadcom,static | libcap2_libs |
| libcom-err2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /usr/lib/x86_64-linux-gnu/libcom_err.so.2 | broadcom,static,vs | libcom-err2_libs |
| libdaemon0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libdaemon.so.0 by /usr/bin/teamd; ELF-needed /usr/lib/x86_64-linux-gnu/libdaemon.so.0.5.0 by /usr/bin/teamd; trace /lib/x86_64-linux-gnu/libdaemon.so.0 | broadcom,static | libdaemon0_libs |
| libdbus-1-3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-1.so.3 by /usr/bin/teamd,/usr/lib/x86_64-linux-gnu/libteamdctl.so.0.1.5; ELF-needed /usr/lib/x86_64-linux-gnu/libdbus-1.so.3.38.3 by /usr/bin/teamd,/usr/lib/x86_64-linux-gnu/libteamdctl.so.0.1.5; trace /lib/x86_64-linux-gnu/libdbus-1.so.3 | broadcom,static,vs | libdbus-1-3_libs |
| libelf1t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libelf-0.194.so by /usr/bin/ip,/usr/lib/x86_64-linux-gnu/libbpf.so.1.6.3; ELF-needed /usr/lib/x86_64-linux-gnu/libelf.so.1 by /usr/bin/ip,/usr/lib/x86_64-linux-gnu/libbpf.so.1.6.3; trace /lib/x86_64-linux-gnu/libelf.so.1 | broadcom,static | libelf1t64_libs |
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
| libjansson4 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libjansson.so.4 by /usr/bin/teamd,/usr/bin/teamdctl; ELF-needed /usr/lib/x86_64-linux-gnu/libjansson.so.4.14.0 by /usr/bin/teamd,/usr/bin/teamdctl; trace /lib/x86_64-linux-gnu/libjansson.so.4 | broadcom,static,vs | libjansson4_libs |
| libk5crypto3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libk5crypto.so.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /lib/x86_64-linux-gnu/libk5crypto.so.3 | broadcom,static,vs | libk5crypto3_libs |
| libkeyutils1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkeyutils.so.1 by /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libkeyutils.so.1.10 by /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /lib/x86_64-linux-gnu/libkeyutils.so.1 | broadcom,static,vs | libkeyutils1_libs |
| libkrb5-3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5.so.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2; ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5.so.3.3 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2; trace /lib/x86_64-linux-gnu/libkrb5.so.3 | broadcom,static,vs | libkrb5-3_libs |
| libkrb5support0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5support.so.0 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1; ELF-needed /usr/lib/x86_64-linux-gnu/libkrb5support.so.0.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libk5crypto.so.3.1; trace /lib/x86_64-linux-gnu/libkrb5support.so.0 | broadcom,static,vs | libkrb5support0_libs |
| libmd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmd.so.0 by /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2; ELF-needed /usr/lib/x86_64-linux-gnu/libmd.so.0.1.0 by /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2; trace /usr/lib/x86_64-linux-gnu/libmd.so.0 | broadcom,static,vs | libmd0_libs |
| libmnl0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmnl.so.0 by /usr/bin/ip; ELF-needed /usr/lib/x86_64-linux-gnu/libmnl.so.0.2.0 by /usr/bin/ip; trace /lib/x86_64-linux-gnu/libmnl.so.0 | broadcom,static | libmnl0_libs |
| libmount1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1 by /usr/bin/mount; ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0 by /usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libmount.so.1 | broadcom,static,vs | libmount1_libs |
| libnettle8t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8.11 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; trace /lib/x86_64-linux-gnu/libnettle.so.8 | broadcom,static,vs | libnettle8t64_libs |
| libnl-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200.26.0 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; trace /lib/x86_64-linux-gnu/libnl-3.so.200 | broadcom,static,vs | libnl-3-200_libs |
| libnl-cli-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-cli-3.so.200 by /usr/lib/x86_64-linux-gnu/libteam.so.5.6.1; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-cli-3.so.200.26.0 by /usr/lib/x86_64-linux-gnu/libteam.so.5.6.1; trace /lib/x86_64-linux-gnu/libnl-cli-3.so.200 | broadcom,static,vs | libnl-cli-3-200_cls libnl-cli-3-200_qdisc |
| libnl-genl-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-genl-3.so.200 by /usr/lib/x86_64-linux-gnu/libteam.so.5.6.1; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-genl-3.so.200.26.0 by /usr/lib/x86_64-linux-gnu/libteam.so.5.6.1; trace /lib/x86_64-linux-gnu/libnl-genl-3.so.200 | broadcom,static,vs | libnl-genl-3-200_libs |
| libnl-nf-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libnl-cli-3.so.200.26.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libnl-cli-3.so.200.26.0; trace /lib/x86_64-linux-gnu/libnl-nf-3.so.200 | broadcom,static,vs | libnl-nf-3-200_libs |
| libnl-route-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200.26.0 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; trace /lib/x86_64-linux-gnu/libnl-route-3.so.200 | broadcom,static,vs | libnl-route-3-200_libs |
| libnorm1t64 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libnorm.so.1 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libnorm.so.1; trace /usr/lib/x86_64-linux-gnu/libnorm.so.1 | broadcom,static,vs | libnorm1t64_libs |
| libp11-kit0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libp11-kit.so.0 | broadcom,static,vs | libp11-kit0_libs |
| libpcre2-8-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0.14.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; trace /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 | broadcom,static,vs | libpcre2-8-0_libs |
| libpgm-5.3-0t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0.0.128 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libpgm-5.3.so.0 | broadcom,static,vs | libpgm-5.3-0t64_libs |
| libproc2-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0 by /usr/bin/pgrep,/usr/bin/ps; ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0.0.2 by /usr/bin/pgrep,/usr/bin/ps; trace /usr/lib/x86_64-linux-gnu/libproc2.so.0 | broadcom,static,vs | libproc2-0_libs |
| libpython3.14-minimal | 23: trace /usr/lib/python3.14/collections/__init__.py; trace /usr/lib/python3.14/contextlib.py; trace /usr/lib/python3.14/copyreg.py | broadcom,vs | libpython3.14-minimal_libs |
| librelp0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; trace /lib/x86_64-linux-gnu/librelp.so.0 | broadcom,static,vs | librelp0_libs |
| libselinux1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libselinux.so.1 by /usr/bin/gnucp,/usr/bin/ip; trace /usr/lib/x86_64-linux-gnu/libselinux.so.1 | broadcom,static,vs | libselinux1_libs |
| libsodium23 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23.3.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libsodium.so.23 | broadcom,static,vs | libsodium23_libs |
| libssl3t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcrypto.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1,/usr/lib/x86_64-linux-gnu/libssl.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libssl.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; trace /usr/lib/x86_64-linux-gnu/libcrypto.so.3 | broadcom,static,vs | libssl3t64_libs |
| libstdc++6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6.0.35 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; trace /usr/lib/x86_64-linux-gnu/libstdc++.so.6 | broadcom,static,vs | libstdc++6_libs |
| libsystemd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0.42.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/x86_64-linux-gnu/libsystemd.so.0 | broadcom,static,vs | libsystemd0_libs |
| libtasn1-6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6.6.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libtasn1.so.6 | broadcom,static,vs | libtasn1-6_libs |
| libtinfo6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6 by /usr/bin/bash,/usr/bin/more; ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6.6 by /usr/bin/bash,/usr/bin/more; trace /usr/lib/x86_64-linux-gnu/libtinfo.so.6 | broadcom,static,vs | libtinfo6_libs |
| libunistring5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5.2.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; trace /lib/x86_64-linux-gnu/libunistring.so.5 | broadcom,static,vs | libunistring5_libs |
| libuuid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1.3.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; trace /usr/lib/x86_64-linux-gnu/libuuid.so.1 | broadcom,static,vs | libuuid1_libs |
| libxxhash0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0.8.3 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; trace /usr/lib/x86_64-linux-gnu/libxxhash.so.0 | broadcom,static,vs | libxxhash0_libs |
| libzmq5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5 by /usr/bin/teamd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5 by /usr/bin/teamd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libzmq.so.5 | broadcom,static,vs | libzmq5_libs |
| libzstd1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3,/usr/lib/x86_64-linux-gnu/libelf-0.194.so; ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1.5.7 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3,/usr/lib/x86_64-linux-gnu/libelf-0.194.so; trace /usr/lib/x86_64-linux-gnu/libzstd.so.1 | broadcom,static,vs | libzstd1_libs |
| mount | 1: trace /usr/bin/mount | broadcom,vs | mount_bins |
| procps | 3: trace /usr/bin/pgrep; trace /usr/bin/pkill; trace /usr/bin/ps | broadcom,vs | procps_bins procps_ps-bin |
| python3-minimal | 1: trace /usr/bin/python3 | broadcom,vs | python3-minimal_python3 |
| python3.14-minimal | 1: trace /usr/bin/python3.14 | broadcom,vs | python3.14-minimal_bins |
| rsyslog | 4: trace /etc/rsyslog.conf; trace /usr/lib/x86_64-linux-gnu/rsyslog/imuxsock.so; trace /usr/lib/x86_64-linux-gnu/rsyslog/lmnet.so | broadcom,vs | rsyslog_bins rsyslog_config rsyslog_modules |
| rsyslog-relp | 1: trace /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so | broadcom,vs | rsyslog-relp_modules |
| rust-coreutils | 10: trace /usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/cargo/bin/coreutils/chmod; trace /usr/lib/cargo/bin/coreutils/echo | broadcom,vs | NO-SDF |
| sysvinit-utils | 2: trace /usr/bin/pidof; trace /usr/sbin/killall5 | broadcom,vs | sysvinit-utils_bins |
| util-linux | 1: trace /usr/bin/logger | broadcom,vs | util-linux_logger |
| zlib1g | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libz.so.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libbpf.so.1.6.3; ELF-needed /usr/lib/x86_64-linux-gnu/libz.so.1.3.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libbpf.so.1.6.3; trace /usr/lib/x86_64-linux-gnu/libz.so.1 | broadcom,static,vs | zlib1g_libs |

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
- `/lib/x86_64-linux-gnu/libteam.so.5`  [broadcom,vs]
- `/lib/x86_64-linux-gnu/libteamdctl.so.0`  [broadcom,vs]
- `/lib/x86_64-linux-gnu/libyang.so.3`  [broadcom,vs]
- `/run/redis/sonic-db/database_config.json`  [broadcom,vs]
- `/usr/bin/pebble`  [broadcom,vs]
- `/usr/bin/start.sh`  [broadcom,vs]
- `/usr/bin/supervisor-proc-exit-listener-rs`  [vs]
- `/usr/bin/teamd`  [broadcom]
- `/usr/bin/teamdctl`  [broadcom]
- `/usr/bin/teammgrd`  [broadcom,vs]
- `/usr/bin/teamsyncd`  [broadcom,vs]
- `/usr/bin/tlm_teamd`  [broadcom,vs]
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
- `/usr/lib/x86_64-linux-gnu/libteam.so.5.6.1`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libteamdctl.so.0.1.5`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libyang.so.3.9.14`  [broadcom,vs]
- `/usr/share/sonic/templates/syslog-layer.yaml`  [broadcom,vs]
- `/usr/share/swss/producer_state_table_apply_view.lua`  [broadcom,vs]
- `/usr/share/swss/table_dump.lua`  [broadcom,vs]
- `/var/lib/pebble/default`  [broadcom,vs]
- `/var/lib/pebble/default/.pebble.state`  [broadcom,vs]
- `/var/lib/pebble/default/layers`  [broadcom,vs]
- `/var/lib/pebble/default/layers/001-rockcraft-docker-teamd.yaml`  [broadcom,vs]
- `/var/run/redis/sonic-db/database_config.json`  [broadcom,vs]

## Traced but absent from this rootfs (failed probes, or build differences: review)

- `/etc/iproute2/group` [broadcom]
- `/etc/libnl/classid` [broadcom,vs]
- `/etc/supervisor/watchdog_processes` [vs]
- `/lib/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/lib/libnuma.so` [broadcom,vs]
- `/lib/libnuma.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libbpf.so.1` [broadcom]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libestr.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libexpat.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libswsscommon.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libteam.so.5` [broadcom]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libteamdctl.so.0` [broadcom]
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
- `/usr/lib/python3.14/__pycache__/contextlib.cpython-314.pyc.132363418433024` [vs]
- `/usr/lib/python3.14/__pycache__/copyreg.cpython-314.pyc.132363417956304` [vs]
- `/usr/lib/python3.14/__pycache__/enum.cpython-314.pyc.132363417946512` [vs]
- `/usr/lib/python3.14/__pycache__/fnmatch.cpython-314.pyc.132363417948912` [vs]
- `/usr/lib/python3.14/__pycache__/functools.cpython-314.pyc.132363417748512` [vs]
- `/usr/lib/python3.14/__pycache__/glob.cpython-314.pyc.132363418418800` [vs]
- `/usr/lib/python3.14/__pycache__/keyword.cpython-314.pyc.132363417944496` [vs]
- `/usr/lib/python3.14/__pycache__/linecache.cpython-314.pyc.132363418429552` [vs]
- `/usr/lib/python3.14/__pycache__/operator.cpython-314.pyc.132363418432800` [vs]
- `/usr/lib/python3.14/__pycache__/reprlib.cpython-314.pyc.132363417944592` [vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc` [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc.132363418429552` [vs]
- `/usr/lib/python3.14/__pycache__/types.cpython-314.pyc.132363417946992` [vs]
- `/usr/lib/python3.14/collections/__pycache__/__init__.cpython-314.pyc.132363417311856` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/__init__.cpython-314.pyc.132363419772480` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/aliases.cpython-314.pyc.132363419777184` [vs]
- `/usr/lib/python3.14/encodings/__pycache__/utf_8.cpython-314.pyc.132363419777296` [vs]
- `/usr/lib/python3.14/pathlib/__pycache__/__init__.cpython-314.pyc.132363418430336` [vs]
- `/usr/lib/python3.14/pathlib/__pycache__/_os.cpython-314.pyc.132363417758368` [vs]
- `/usr/lib/python3.14/re/__pycache__/__init__.cpython-314.pyc.132363417312640` [vs]
- `/usr/lib/python3.14/re/__pycache__/_casefix.cpython-314.pyc.132363417757472` [vs]
- `/usr/lib/python3.14/re/__pycache__/_compiler.cpython-314.pyc.132363417753664` [vs]
- `/usr/lib/python3.14/re/__pycache__/_constants.cpython-314.pyc.132363417757584` [vs]
- `/usr/lib/python3.14/re/__pycache__/_parser.cpython-314.pyc.132363417754000` [vs]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/logger.cpython-314.pyc.123137667682096` [broadcom]
- `/usr/lib/python3.14/site-packages/sonic_py_common/__pycache__/logger.cpython-314.pyc.132363417872432` [vs]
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
- `/var/lib/docker/overlay2/1dab7d7932df463d6d325067120dd13578fe5c6a746c7d67a201be76f2ffd215/merged` [vs]
- `/var/lib/docker/overlay2/2d737ffd61a0f1a72b97ed6dac5d2ec3776afb0610557c4b75267c0537b821cc/merged` [broadcom]
- `/var/lib/pebble/default/.pebble.state.102289299~` [vs]
- `/var/lib/pebble/default/.pebble.state.1043902341~` [vs]
- `/var/lib/pebble/default/.pebble.state.1056271584~` [vs]
- `/var/lib/pebble/default/.pebble.state.1058247222~` [vs]
- `/var/lib/pebble/default/.pebble.state.1060073432~` [vs]
- `/var/lib/pebble/default/.pebble.state.1072519047~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1085912063~` [vs]
- `/var/lib/pebble/default/.pebble.state.1100062313~` [vs]
- `/var/lib/pebble/default/.pebble.state.1144290921~` [vs]
- `/var/lib/pebble/default/.pebble.state.1154577931~` [vs]
- `/var/lib/pebble/default/.pebble.state.1190993324~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1222647288~` [vs]
- `/var/lib/pebble/default/.pebble.state.1229665498~` [vs]
- `/var/lib/pebble/default/.pebble.state.1241452149~` [vs]
- `/var/lib/pebble/default/.pebble.state.1250081035~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1280400975~` [vs]
- `/var/lib/pebble/default/.pebble.state.1287673365~` [vs]
- `/var/lib/pebble/default/.pebble.state.1297948330~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1351798933~` [vs]
- `/var/lib/pebble/default/.pebble.state.1362413360~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1379218829~` [vs]
- `/var/lib/pebble/default/.pebble.state.1379778854~` [vs]
- `/var/lib/pebble/default/.pebble.state.1386218398~` [vs]
- `/var/lib/pebble/default/.pebble.state.1406218888~` [vs]
- `/var/lib/pebble/default/.pebble.state.1423726644~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1458241984~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1468377734~` [vs]
- `/var/lib/pebble/default/.pebble.state.1490734735~` [vs]
- `/var/lib/pebble/default/.pebble.state.149503116~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1506145863~` [vs]
- `/var/lib/pebble/default/.pebble.state.1508472792~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1518166272~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1538091067~` [vs]
- `/var/lib/pebble/default/.pebble.state.1545634970~` [vs]
- `/var/lib/pebble/default/.pebble.state.1546192292~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1554579563~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1593010955~` [vs]
- `/var/lib/pebble/default/.pebble.state.1628953652~` [vs]
- `/var/lib/pebble/default/.pebble.state.16309498~` [vs]
- `/var/lib/pebble/default/.pebble.state.167992176~` [vs]
- `/var/lib/pebble/default/.pebble.state.1688541820~` [vs]
- `/var/lib/pebble/default/.pebble.state.1715420561~` [vs]
- `/var/lib/pebble/default/.pebble.state.1718515878~` [vs]
- `/var/lib/pebble/default/.pebble.state.1725114253~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1742798089~` [vs]
- `/var/lib/pebble/default/.pebble.state.1749917012~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1776158791~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1778483833~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.178608418~` [vs]
- `/var/lib/pebble/default/.pebble.state.1803254589~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1809022916~` [vs]
- `/var/lib/pebble/default/.pebble.state.1844846336~` [vs]
- `/var/lib/pebble/default/.pebble.state.1854124199~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1895274382~` [vs]
- `/var/lib/pebble/default/.pebble.state.190029835~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1919993646~` [vs]
- `/var/lib/pebble/default/.pebble.state.1931340696~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1943081320~` [vs]
- `/var/lib/pebble/default/.pebble.state.1984851128~` [vs]
- `/var/lib/pebble/default/.pebble.state.1986810369~` [vs]
- `/var/lib/pebble/default/.pebble.state.1998210514~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2004308594~` [vs]
- `/var/lib/pebble/default/.pebble.state.2021829924~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2028425249~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2039435358~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.206321097~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2063301435~` [vs]
- `/var/lib/pebble/default/.pebble.state.206530548~` [vs]
- `/var/lib/pebble/default/.pebble.state.2085502822~` [vs]
- `/var/lib/pebble/default/.pebble.state.2105313389~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2127260630~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2141495131~` [vs]
- `/var/lib/pebble/default/.pebble.state.2168354508~` [vs]
- `/var/lib/pebble/default/.pebble.state.2191458791~` [vs]
- `/var/lib/pebble/default/.pebble.state.2235287985~` [vs]
- `/var/lib/pebble/default/.pebble.state.224156117~` [vs]
- `/var/lib/pebble/default/.pebble.state.2243934554~` [vs]
- `/var/lib/pebble/default/.pebble.state.2250696779~` [vs]
- `/var/lib/pebble/default/.pebble.state.2311493287~` [vs]
- `/var/lib/pebble/default/.pebble.state.2330673016~` [vs]
- `/var/lib/pebble/default/.pebble.state.234297876~` [vs]
- `/var/lib/pebble/default/.pebble.state.2343523149~` [vs]
- `/var/lib/pebble/default/.pebble.state.2346656600~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2349392171~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2351288701~` [vs]
- `/var/lib/pebble/default/.pebble.state.2365665293~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2366148785~` [vs]
- `/var/lib/pebble/default/.pebble.state.2394943831~` [vs]
- `/var/lib/pebble/default/.pebble.state.2406040013~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2458864808~` [vs]
- `/var/lib/pebble/default/.pebble.state.2468520075~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2474105370~` [vs]
- `/var/lib/pebble/default/.pebble.state.2488352711~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2508201395~` [vs]
- `/var/lib/pebble/default/.pebble.state.2551277039~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2555881807~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2556148814~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2576134760~` [vs]
- `/var/lib/pebble/default/.pebble.state.2579873712~` [vs]
- `/var/lib/pebble/default/.pebble.state.2593967362~` [vs]
- `/var/lib/pebble/default/.pebble.state.2606118561~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2638166996~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2640656104~` [vs]
- `/var/lib/pebble/default/.pebble.state.2646099972~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2656378623~` [vs]
- `/var/lib/pebble/default/.pebble.state.2679422152~` [vs]
- `/var/lib/pebble/default/.pebble.state.2697773767~` [vs]
- `/var/lib/pebble/default/.pebble.state.2711114928~` [vs]
- `/var/lib/pebble/default/.pebble.state.2715271145~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2715658208~` [vs]
- `/var/lib/pebble/default/.pebble.state.2716167863~` [vs]
- `/var/lib/pebble/default/.pebble.state.2722078922~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2729927477~` [vs]
- `/var/lib/pebble/default/.pebble.state.2759990169~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2836278893~` [vs]
- `/var/lib/pebble/default/.pebble.state.2854221077~` [vs]
- `/var/lib/pebble/default/.pebble.state.2866126422~` [vs]
- `/var/lib/pebble/default/.pebble.state.2873470~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2876402969~` [vs]
- `/var/lib/pebble/default/.pebble.state.2879667088~` [vs]
- `/var/lib/pebble/default/.pebble.state.2880996274~` [vs]
- `/var/lib/pebble/default/.pebble.state.2911503608~` [vs]
- `/var/lib/pebble/default/.pebble.state.2917927224~` [vs]
- `/var/lib/pebble/default/.pebble.state.2951593640~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2966425466~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2973460779~` [vs]
- `/var/lib/pebble/default/.pebble.state.2977308175~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2979928231~` [vs]
- `/var/lib/pebble/default/.pebble.state.298253278~` [vs]
- `/var/lib/pebble/default/.pebble.state.2984116650~` [vs]
- `/var/lib/pebble/default/.pebble.state.3015343542~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3048070253~` [vs]
- `/var/lib/pebble/default/.pebble.state.3054877021~` [vs]
- `/var/lib/pebble/default/.pebble.state.3067010720~` [vs]
- `/var/lib/pebble/default/.pebble.state.307179294~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3072987942~` [vs]
- `/var/lib/pebble/default/.pebble.state.3077885860~` [vs]
- `/var/lib/pebble/default/.pebble.state.3085372653~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3094395937~` [vs]
- `/var/lib/pebble/default/.pebble.state.3103871135~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3106472475~` [vs]
- `/var/lib/pebble/default/.pebble.state.3129491453~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3136624653~` [vs]
- `/var/lib/pebble/default/.pebble.state.3152837410~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3187226290~` [vs]
- `/var/lib/pebble/default/.pebble.state.3190006151~` [vs]
- `/var/lib/pebble/default/.pebble.state.3190152099~` [vs]
- `/var/lib/pebble/default/.pebble.state.3249745857~` [vs]
- `/var/lib/pebble/default/.pebble.state.3251499757~` [vs]
- `/var/lib/pebble/default/.pebble.state.326559068~` [vs]
- `/var/lib/pebble/default/.pebble.state.3281642580~` [vs]
- `/var/lib/pebble/default/.pebble.state.3282452907~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3310497293~` [vs]
- `/var/lib/pebble/default/.pebble.state.3335055440~` [vs]
- `/var/lib/pebble/default/.pebble.state.3349730084~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3350939082~` [vs]
- `/var/lib/pebble/default/.pebble.state.339794928~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3438511755~` [vs]
- `/var/lib/pebble/default/.pebble.state.344592216~` [vs]
- `/var/lib/pebble/default/.pebble.state.3467109723~` [vs]
- `/var/lib/pebble/default/.pebble.state.3497081535~` [vs]
- `/var/lib/pebble/default/.pebble.state.3502104903~` [vs]
- `/var/lib/pebble/default/.pebble.state.3509746236~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3521755850~` [vs]
- `/var/lib/pebble/default/.pebble.state.3550483657~` [vs]
- `/var/lib/pebble/default/.pebble.state.3550488668~` [vs]
- `/var/lib/pebble/default/.pebble.state.3553152629~` [vs]
- `/var/lib/pebble/default/.pebble.state.3579306635~` [vs]
- `/var/lib/pebble/default/.pebble.state.3581455535~` [vs]
- `/var/lib/pebble/default/.pebble.state.3595938786~` [vs]
- `/var/lib/pebble/default/.pebble.state.3596779891~` [vs]
- `/var/lib/pebble/default/.pebble.state.3614164071~` [vs]
- `/var/lib/pebble/default/.pebble.state.3645614009~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3648285980~` [vs]
- `/var/lib/pebble/default/.pebble.state.3653478418~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3667900301~` [vs]
- `/var/lib/pebble/default/.pebble.state.3726159221~` [vs]
- `/var/lib/pebble/default/.pebble.state.3747525233~` [vs]
- `/var/lib/pebble/default/.pebble.state.3757398863~` [vs]
- `/var/lib/pebble/default/.pebble.state.3761719226~` [vs]
- `/var/lib/pebble/default/.pebble.state.3782830237~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3792880633~` [vs]
- `/var/lib/pebble/default/.pebble.state.3814081012~` [vs]
- `/var/lib/pebble/default/.pebble.state.3834084432~` [vs]
- `/var/lib/pebble/default/.pebble.state.3872104987~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3872597431~` [vs]
- `/var/lib/pebble/default/.pebble.state.3897819123~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3919346482~` [vs]
- `/var/lib/pebble/default/.pebble.state.3936106705~` [vs]
- `/var/lib/pebble/default/.pebble.state.4005671012~` [vs]
- `/var/lib/pebble/default/.pebble.state.4015059252~` [vs]
- `/var/lib/pebble/default/.pebble.state.4024699874~` [vs]
- `/var/lib/pebble/default/.pebble.state.4080750088~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4115532780~` [vs]
- `/var/lib/pebble/default/.pebble.state.412067165~` [vs]
- `/var/lib/pebble/default/.pebble.state.4149738580~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4151576677~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4151613245~` [vs]
- `/var/lib/pebble/default/.pebble.state.4278359244~` [vs]
- `/var/lib/pebble/default/.pebble.state.4281733652~` [vs]
- `/var/lib/pebble/default/.pebble.state.453447824~` [vs]
- `/var/lib/pebble/default/.pebble.state.489947576~` [vs]
- `/var/lib/pebble/default/.pebble.state.49532589~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.546540420~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.579886455~` [vs]
- `/var/lib/pebble/default/.pebble.state.579937892~` [vs]
- `/var/lib/pebble/default/.pebble.state.602081487~` [vs]
- `/var/lib/pebble/default/.pebble.state.619102619~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.629656516~` [vs]
- `/var/lib/pebble/default/.pebble.state.642072360~` [vs]
- `/var/lib/pebble/default/.pebble.state.655436953~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.697529671~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.706435900~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.711809185~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.721387284~` [vs]
- `/var/lib/pebble/default/.pebble.state.725748886~` [vs]
- `/var/lib/pebble/default/.pebble.state.732776565~` [vs]
- `/var/lib/pebble/default/.pebble.state.7643076~` [vs]
- `/var/lib/pebble/default/.pebble.state.784812972~` [vs]
- `/var/lib/pebble/default/.pebble.state.811576765~` [vs]
- `/var/lib/pebble/default/.pebble.state.844659236~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.85633335~` [vs]
- `/var/lib/pebble/default/.pebble.state.866726492~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.881342732~` [vs]
- `/var/lib/pebble/default/.pebble.state.905986732~` [vs]
- `/var/lib/pebble/default/.pebble.state.92452489~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.951710515~` [vs]
- `/var/run/teamd` [broadcom,vs]
- `/var/run/teamd/PortChannel200.pid` [broadcom]
- `/var/warmboot/teamd/0` [broadcom]
- `/var/warmboot/teamd/2` [broadcom]
- `/var/warmboot/teamd/Ethernet0` [broadcom]
- `/var/warmboot/teamd/Ethernet4` [broadcom]
- `/var/warmboot/teamd/PortChannel200` [broadcom]

## Missing libraries (NEEDED but not found in rootfs)


## Diff against /home/yan.jiang@canonical.com/repos/sonic-buildimage/dockers/docker-teamd/rockcraft.yaml

Unused (in recipe, no evidence): iputils-ping, jq, libprotobuf32t64, libpython3.14, libwrap0, net-tools, python3, python3-cffi-backend, python3-redis, python3-venv, python3-yaml, redis-tools

Used but not in recipe (came in as Depends): base-files, bash, coreutils-from-uutils, dash, gnu-coreutils, grep, libacl1, libattr1, libblkid1, libbpf1, libbsd0, libc-bin, libc6, libcap2, libcom-err2, libelf1t64, libestr0, libexpat1, libfastjson4, libffi8, libgcc-s1, libgmp10, libgnutls30t64, libgssapi-krb5-2, libhogweed6t64, libidn2-0, libk5crypto3, libkeyutils1, libkrb5-3, libkrb5support0, libmd0, libmnl0, libmount1, libnettle8t64, libnl-3-200, libnl-genl-3-200, libnl-nf-3-200, libnl-route-3-200, libnorm1t64, libp11-kit0, libpcre2-8-0, libpgm-5.3-0t64, libproc2-0, libpython3.14-minimal, librelp0, libselinux1, libsodium23, libssl3t64, libstdc++6, libsystemd0, libtasn1-6, libtinfo6, libunistring5, libuuid1, libzstd1, mount, procps, python3-minimal, python3.14-minimal, rust-coreutils, sysvinit-utils, util-linux, zlib1g
