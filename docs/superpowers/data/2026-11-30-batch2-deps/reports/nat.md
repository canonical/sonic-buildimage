# Real dependencies: traces/vs/nat/rootfs-pruned.tar

| package | evidence (count, sample) | platforms | covering slices |
|---|---|---|---|
| base-files | 1: trace /etc/host.conf | broadcom,vs | base-files_release-info |
| bash | 1: trace /usr/bin/bash | broadcom,vs | bash_bins |
| conntrack | 1: trace /usr/sbin/conntrack | broadcom,vs | conntrack_bins |
| coreutils-from-uutils | 10: trace /usr/bin/cat; trace /usr/bin/chmod; trace /usr/bin/cp | broadcom,vs | NO-SDF |
| dash | 2: trace /bin/sh; trace /usr/bin/dash | broadcom,vs | dash_bins |
| gnu-coreutils | 2: trace /usr/bin/gnucp; trace /usr/bin/gnurm | broadcom,vs | gnu-coreutils_cp-bin gnu-coreutils_rm-bin |
| grep | 1: trace /usr/bin/grep | broadcom,vs | grep_bins |
| iptables | 6: trace /usr/lib/x86_64-linux-gnu/xtables/libxt_DNAT.so; trace /usr/lib/x86_64-linux-gnu/xtables/libxt_MARK.so; trace /usr/lib/x86_64-linux-gnu/xtables/libxt_NAT.so | broadcom,vs | iptables_bins iptables_libs |
| libacl1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libacl.so.1.1.2302 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libacl.so.1 | broadcom,static,vs | libacl1_libs |
| libattr1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1 by /usr/bin/gnucp; ELF-needed /usr/lib/x86_64-linux-gnu/libattr.so.1.1.2502 by /usr/bin/gnucp; trace /usr/lib/x86_64-linux-gnu/libattr.so.1 | broadcom,static,vs | libattr1_libs |
| libblkid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; ELF-needed /usr/lib/x86_64-linux-gnu/libblkid.so.1.1.0 by /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0; trace /usr/lib/x86_64-linux-gnu/libblkid.so.1 | broadcom,static,vs | libblkid1_libs |
| libboost-serialization1.83.0 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0; trace /usr/lib/x86_64-linux-gnu/libboost_serialization.so.1.83.0 | broadcom,static,vs | libboost-serialization1.83.0_libs |
| libbsd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libbsd.so.0.12.2 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /usr/lib/x86_64-linux-gnu/libbsd.so.0 | broadcom,static,vs | libbsd0_libs |
| libc-bin | 1: trace /usr/lib/locale/C.utf8/LC_CTYPE | broadcom,vs | libc-bin_locale |
| libc6 | 9: ELF-needed /lib64/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 by /usr/bin/bash,/usr/bin/buffermgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libc.so.6 by /usr/bin/bash,/usr/bin/buffermgrd | broadcom,static,vs | libc6_gconv libc6_iconv-config libc6_libs |
| libcom-err2 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; ELF-needed /usr/lib/x86_64-linux-gnu/libcom_err.so.2.1 by /usr/lib/x86_64-linux-gnu/libgssapi_krb5.so.2.2,/usr/lib/x86_64-linux-gnu/libkrb5.so.3.3; trace /usr/lib/x86_64-linux-gnu/libcom_err.so.2 | broadcom,static,vs | libcom-err2_libs |
| libestr0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0 by /usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libestr.so.0.0.0 by /usr/sbin/rsyslogd; trace /lib/x86_64-linux-gnu/libestr.so.0 | broadcom,static,vs | libestr0_libs |
| libexpat1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0; ELF-needed /usr/lib/x86_64-linux-gnu/libexpat.so.1.11.2 by /usr/bin/python3.14,/usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0; trace /lib/x86_64-linux-gnu/libexpat.so.1 | broadcom,static,vs | libexpat1_libs |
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
| libmnl0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmnl.so.0 by /usr/lib/x86_64-linux-gnu/libnetfilter_conntrack.so.3.8.0,/usr/lib/x86_64-linux-gnu/libnftnl.so.11.7.0; ELF-needed /usr/lib/x86_64-linux-gnu/libmnl.so.0.2.0 by /usr/lib/x86_64-linux-gnu/libnetfilter_conntrack.so.3.8.0,/usr/lib/x86_64-linux-gnu/libnftnl.so.11.7.0; trace /lib/x86_64-linux-gnu/libmnl.so.0 | broadcom,static,vs | libmnl0_libs |
| libmount1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1 by /usr/bin/mount; ELF-needed /usr/lib/x86_64-linux-gnu/libmount.so.1.1.0 by /usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libmount.so.1 | broadcom,static,vs | libmount1_libs |
| libnetfilter-conntrack3 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnetfilter_conntrack.so.3 by /usr/sbin/conntrack; ELF-needed /usr/lib/x86_64-linux-gnu/libnetfilter_conntrack.so.3.8.0 by /usr/sbin/conntrack; trace /lib/x86_64-linux-gnu/libnetfilter_conntrack.so.3 | broadcom,static,vs | libnetfilter-conntrack3_libs |
| libnettle8t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; ELF-needed /usr/lib/x86_64-linux-gnu/libnettle.so.8.11 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libhogweed.so.6.11; trace /lib/x86_64-linux-gnu/libnettle.so.8 | broadcom,static,vs | libnettle8t64_libs |
| libnfnetlink0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnfnetlink.so.0 by /usr/lib/x86_64-linux-gnu/libnetfilter_conntrack.so.3.8.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnfnetlink.so.0.2.0 by /usr/lib/x86_64-linux-gnu/libnetfilter_conntrack.so.3.8.0; trace /lib/x86_64-linux-gnu/libnfnetlink.so.0 | broadcom,static,vs | libnfnetlink0_libs |
| libnftnl11 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnftnl.so.11 by /usr/sbin/xtables-nft-multi; ELF-needed /usr/lib/x86_64-linux-gnu/libnftnl.so.11.7.0 by /usr/sbin/xtables-nft-multi; trace /lib/x86_64-linux-gnu/libnftnl.so.11 | broadcom,static,vs | libnftnl11_libs |
| libnl-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-3.so.200.26.0 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; trace /lib/x86_64-linux-gnu/libnl-3.so.200 | broadcom,static,vs | libnl-3-200_libs |
| libnl-nf-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-nf-3.so.200.26.0 by /usr/bin/natsyncd,/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libnl-nf-3.so.200 | broadcom,static,vs | libnl-nf-3-200_libs |
| libnl-route-3-200 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; ELF-needed /usr/lib/x86_64-linux-gnu/libnl-route-3.so.200.26.0 by /usr/bin/fdbsyncd,/usr/bin/fpmsyncd; trace /lib/x86_64-linux-gnu/libnl-route-3.so.200 | broadcom,static,vs | libnl-route-3-200_libs |
| libnorm1t64 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libnorm.so.1 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libnorm.so.1; trace /usr/lib/x86_64-linux-gnu/libnorm.so.1 | broadcom,static,vs | libnorm1t64_libs |
| libp11-kit0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libp11-kit.so.0.4.8 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libp11-kit.so.0 | broadcom,static,vs | libp11-kit0_libs |
| libpcre2-8-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; ELF-needed /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0.14.0 by /usr/bin/grep,/usr/lib/x86_64-linux-gnu/libselinux.so.1; trace /usr/lib/x86_64-linux-gnu/libpcre2-8.so.0 | broadcom,static,vs | libpcre2-8-0_libs |
| libpgm-5.3-0t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libpgm-5.3.so.0.0.128 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libpgm-5.3.so.0 | broadcom,static,vs | libpgm-5.3-0t64_libs |
| libproc2-0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0 by /usr/bin/pgrep,/usr/bin/ps; ELF-needed /usr/lib/x86_64-linux-gnu/libproc2.so.0.0.2 by /usr/bin/pgrep,/usr/bin/ps; trace /usr/lib/x86_64-linux-gnu/libproc2.so.0 | broadcom,static,vs | libproc2-0_libs |
| libpython3.14 | 3: ELF-needed /usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0 by /usr/lib/python3/dist-packages/swsscommon/_swsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libpython3.14.so.1.0; trace /usr/lib/x86_64-linux-gnu/libpython3.14.so.1.0 | broadcom,static,vs | libpython3.14_libs |
| libpython3.14-minimal | 33: trace /usr/lib/python3.14/_py_warnings.py; trace /usr/lib/python3.14/_weakrefset.py; trace /usr/lib/python3.14/collections/__init__.py | broadcom,vs | libpython3.14-minimal_libs |
| librelp0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; ELF-needed /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1 by /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so; trace /lib/x86_64-linux-gnu/librelp.so.0 | broadcom,static,vs | librelp0_libs |
| libselinux1 | 2: ELF-needed /usr/lib/x86_64-linux-gnu/libselinux.so.1 by /usr/bin/gnucp,/usr/bin/mount; trace /usr/lib/x86_64-linux-gnu/libselinux.so.1 | broadcom,static,vs | libselinux1_libs |
| libsodium23 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; ELF-needed /usr/lib/x86_64-linux-gnu/libsodium.so.23.3.0 by /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5; trace /lib/x86_64-linux-gnu/libsodium.so.23 | broadcom,static,vs | libsodium23_libs |
| libssl3t64 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libcrypto.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1,/usr/lib/x86_64-linux-gnu/libssl.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libssl.so.3 by /usr/lib/x86_64-linux-gnu/librelp.so.0.5.1; trace /usr/lib/x86_64-linux-gnu/libcrypto.so.3 | broadcom,static,vs | libssl3t64_libs |
| libstdc++6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; ELF-needed /usr/lib/x86_64-linux-gnu/libstdc++.so.6.0.35 by /usr/bin/buffermgrd,/usr/bin/coppmgrd; trace /usr/lib/x86_64-linux-gnu/libstdc++.so.6 | broadcom,static,vs | libstdc++6_libs |
| libsystemd0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; ELF-needed /usr/lib/x86_64-linux-gnu/libsystemd.so.0.42.0 by /usr/bin/logger,/usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/x86_64-linux-gnu/libsystemd.so.0 | broadcom,static,vs | libsystemd0_libs |
| libtasn1-6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; ELF-needed /usr/lib/x86_64-linux-gnu/libtasn1.so.6.6.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1; trace /lib/x86_64-linux-gnu/libtasn1.so.6 | broadcom,static,vs | libtasn1-6_libs |
| libtinfo6 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6 by /usr/bin/bash,/usr/bin/more; ELF-needed /usr/lib/x86_64-linux-gnu/libtinfo.so.6.6 by /usr/bin/bash,/usr/bin/more; trace /usr/lib/x86_64-linux-gnu/libtinfo.so.6 | broadcom,static,vs | libtinfo6_libs |
| libunistring5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; ELF-needed /usr/lib/x86_64-linux-gnu/libunistring.so.5.2.0 by /usr/lib/x86_64-linux-gnu/libgnutls.so.30.41.1,/usr/lib/x86_64-linux-gnu/libidn2.so.0.4.0; trace /lib/x86_64-linux-gnu/libunistring.so.5 | broadcom,static,vs | libunistring5_libs |
| libuuid1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; ELF-needed /usr/lib/x86_64-linux-gnu/libuuid.so.1.3.0 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0,/usr/sbin/rsyslogd; trace /usr/lib/x86_64-linux-gnu/libuuid.so.1 | broadcom,static,vs | libuuid1_libs |
| libxtables12 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libxtables.so.12 by /usr/lib/x86_64-linux-gnu/xtables/libxt_MARK.so,/usr/lib/x86_64-linux-gnu/xtables/libxt_NAT.so; ELF-needed /usr/lib/x86_64-linux-gnu/libxtables.so.12.7.0 by /usr/lib/x86_64-linux-gnu/xtables/libxt_MARK.so,/usr/lib/x86_64-linux-gnu/xtables/libxt_NAT.so; trace /lib/x86_64-linux-gnu/libxtables.so.12 | broadcom,static,vs | libxtables12_libs |
| libxxhash0 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; ELF-needed /usr/lib/x86_64-linux-gnu/libxxhash.so.0.8.3 by /usr/lib/x86_64-linux-gnu/libyang.so.3.9.14; trace /usr/lib/x86_64-linux-gnu/libxxhash.so.0 | broadcom,static,vs | libxxhash0_libs |
| libzmq5 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; ELF-needed /usr/lib/x86_64-linux-gnu/libzmq.so.5.2.5 by /usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0; trace /lib/x86_64-linux-gnu/libzmq.so.5 | broadcom,static,vs | libzmq5_libs |
| libzstd1 | 4: ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; ELF-needed /usr/lib/x86_64-linux-gnu/libzstd.so.1.5.7 by /usr/lib/x86_64-linux-gnu/libcrypto.so.3; trace /usr/lib/x86_64-linux-gnu/libzstd.so.1 | broadcom,static,vs | libzstd1_libs |
| mount | 1: trace /usr/bin/mount | broadcom,vs | mount_bins |
| netbase | 1: trace /etc/protocols | broadcom,vs | netbase_config |
| procps | 2: trace /usr/bin/pgrep; trace /usr/bin/ps | broadcom,vs | procps_bins procps_ps-bin |
| python3-minimal | 1: trace /usr/bin/python3 | broadcom,vs | python3-minimal_python3 |
| python3.14-minimal | 1: trace /usr/bin/python3.14 | broadcom,vs | python3.14-minimal_bins |
| rsyslog | 4: trace /etc/rsyslog.conf; trace /usr/lib/x86_64-linux-gnu/rsyslog/imuxsock.so; trace /usr/lib/x86_64-linux-gnu/rsyslog/lmnet.so | broadcom,vs | rsyslog_bins rsyslog_config rsyslog_modules |
| rsyslog-relp | 1: trace /usr/lib/x86_64-linux-gnu/rsyslog/omrelp.so | broadcom,vs | rsyslog-relp_modules |
| rust-coreutils | 9: trace /usr/lib/cargo/bin/coreutils/cat; trace /usr/lib/cargo/bin/coreutils/chmod; trace /usr/lib/cargo/bin/coreutils/env | broadcom,vs | NO-SDF |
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
- `/sbin/iptables`  [broadcom,vs]
- `/usr/bin`  [broadcom,vs]
- `/usr/bin/natmgrd`  [broadcom,vs]
- `/usr/bin/natsyncd`  [broadcom,vs]
- `/usr/bin/pebble`  [broadcom,vs]
- `/usr/bin/restore_nat_entries.py`  [broadcom,vs]
- `/usr/bin/start.sh`  [broadcom,vs]
- `/usr/bin/supervisor-proc-exit-listener-rs`  [vs]
- `/usr/lib/python3.14`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/_py_warnings.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/_weakrefset.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/contextlib.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/copyreg.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/enum.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/fnmatch.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/functools.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/glob.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/keyword.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/linecache.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/locale.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/operator.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/reprlib.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/selectors.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/signal.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/sitecustomize.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/subprocess.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/threading.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/token.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/tokenize.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/types.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3.14/__pycache__/warnings.cpython-314.pyc`  [broadcom,vs]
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
- `/usr/lib/python3/dist-packages/swsscommon`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/__init__.py`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/__pycache__/__init__.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/__pycache__/swsscommon.cpython-314.pyc`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/_swsscommon.so`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/_swsscommon.so.0.0.0`  [broadcom,vs]
- `/usr/lib/python3/dist-packages/swsscommon/swsscommon.py`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libswsscommon.so.0.0.0`  [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libyang.so.3.9.14`  [broadcom,vs]
- `/usr/share/sonic/templates/syslog-layer.yaml`  [broadcom,vs]
- `/usr/share/swss/producer_state_table_apply_view.lua`  [broadcom,vs]
- `/var/lib/pebble/default`  [broadcom,vs]
- `/var/lib/pebble/default/.pebble.state`  [broadcom,vs]
- `/var/lib/pebble/default/layers`  [broadcom,vs]
- `/var/lib/pebble/default/layers/001-rockcraft-docker-nat.yaml`  [broadcom,vs]
- `/var/run/redis/sonic-db/database_config.json`  [broadcom,vs]

## Traced but absent from this rootfs (failed probes, or build differences: review)

- `/etc/libnl/classid` [broadcom,vs]
- `/etc/supervisor/watchdog_processes` [vs]
- `/lib/glibc-hwcaps/x86-64-v2/libnss_db.so.2` [broadcom,vs]
- `/lib/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/glibc-hwcaps/x86-64-v3/libnss_db.so.2` [vs]
- `/lib/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/lib/libnss_db.so.2` [broadcom,vs]
- `/lib/libnuma.so` [broadcom,vs]
- `/lib/libnuma.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libestr.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libexpat.so.1` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libmnl.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libswsscommon.so.0` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libxtables.so.12` [broadcom,vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libestr.so.0` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libexpat.so.1` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libmnl.so.0` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libswsscommon.so.0` [vs]
- `/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libxtables.so.12` [vs]
- `/lib/x86_64-linux-gnu/libnss_db.so.2` [broadcom,vs]
- `/lib/x86_64-linux-gnu/libnuma.so` [broadcom,vs]
- `/lib/x86_64-linux-gnu/libnuma.so.1` [broadcom,vs]
- `/root/.config/pebble/cli.json` [broadcom,vs]
- `/runc` [broadcom,vs]
- `/tmp/rd` [broadcom,vs]
- `/usr/bin/pybuilddir.txt` [broadcom,vs]
- `/usr/bin/python3.14._pth` [broadcom,vs]
- `/usr/bin/python3._pth` [broadcom,vs]
- `/usr/bin/pyvenv.cfg` [broadcom,vs]
- `/usr/lib/glibc-hwcaps/x86-64-v2/libnss_db.so.2` [broadcom,vs]
- `/usr/lib/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/usr/lib/glibc-hwcaps/x86-64-v3/libnss_db.so.2` [vs]
- `/usr/lib/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/usr/lib/libnss_db.so.2` [broadcom,vs]
- `/usr/lib/libnuma.so` [broadcom,vs]
- `/usr/lib/libnuma.so.1` [broadcom,vs]
- `/usr/lib/locale/C.UTF-8/LC_CTYPE` [broadcom,vs]
- `/usr/lib/locale/locale-archive` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnss_db.so.2` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v2/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnss_db.so.2` [vs]
- `/usr/lib/x86_64-linux-gnu/glibc-hwcaps/x86-64-v3/libnuma.so` [vs]
- `/usr/lib/x86_64-linux-gnu/libnss_db.so.2` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so` [broadcom,vs]
- `/usr/lib/x86_64-linux-gnu/libnuma.so.1` [broadcom,vs]
- `/usr/pyvenv.cfg` [broadcom,vs]
- `/usr/share/coreutils/locales/cat/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/chmod/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/env/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/ls/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/mkdir/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/sleep/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/tail/en-US.ftl` [broadcom,vs]
- `/usr/share/coreutils/locales/touch/en-US.ftl` [broadcom,vs]
- `/usr/share/locale/locale.alias` [broadcom,vs]
- `/var/lib/crypto-config/profiles/current/gnutls.conf` [broadcom,vs]
- `/var/lib/docker/overlay2/08b0537ecf275e90bd191946f784effc4c6cabd87f7fa6dd9b0f048585ddf364/merged` [vs]
- `/var/lib/docker/overlay2/f99e86b9a1ee2f0d919782c95ef5d6438a1f0c846aca4ce3e17ef0680ab4b951/merged` [broadcom]
- `/var/lib/pebble/default/.pebble.state.102491087~` [vs]
- `/var/lib/pebble/default/.pebble.state.1076724932~` [vs]
- `/var/lib/pebble/default/.pebble.state.109462248~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1143988023~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1167308037~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1185886679~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1202623096~` [vs]
- `/var/lib/pebble/default/.pebble.state.1213207788~` [vs]
- `/var/lib/pebble/default/.pebble.state.1218467273~` [vs]
- `/var/lib/pebble/default/.pebble.state.1241739192~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1245150774~` [vs]
- `/var/lib/pebble/default/.pebble.state.1253760849~` [vs]
- `/var/lib/pebble/default/.pebble.state.1276941721~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1296362826~` [vs]
- `/var/lib/pebble/default/.pebble.state.1304774276~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1319794907~` [vs]
- `/var/lib/pebble/default/.pebble.state.1323819629~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1334849799~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1398535043~` [vs]
- `/var/lib/pebble/default/.pebble.state.1412889314~` [vs]
- `/var/lib/pebble/default/.pebble.state.1449581998~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1525915069~` [vs]
- `/var/lib/pebble/default/.pebble.state.1553964076~` [vs]
- `/var/lib/pebble/default/.pebble.state.1576130294~` [vs]
- `/var/lib/pebble/default/.pebble.state.1600813410~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1626363447~` [vs]
- `/var/lib/pebble/default/.pebble.state.1651625349~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.166039362~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1661084956~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1675217691~` [vs]
- `/var/lib/pebble/default/.pebble.state.1680885366~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1718893147~` [vs]
- `/var/lib/pebble/default/.pebble.state.1728273997~` [vs]
- `/var/lib/pebble/default/.pebble.state.1755383689~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1777648484~` [vs]
- `/var/lib/pebble/default/.pebble.state.1802590212~` [vs]
- `/var/lib/pebble/default/.pebble.state.1809187231~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1828118890~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1830134572~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1833869562~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1839172614~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1871813004~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.187364690~` [vs]
- `/var/lib/pebble/default/.pebble.state.1879606703~` [vs]
- `/var/lib/pebble/default/.pebble.state.1926204514~` [vs]
- `/var/lib/pebble/default/.pebble.state.1932940656~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1948258240~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.1999005946~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2007885546~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2059600449~` [vs]
- `/var/lib/pebble/default/.pebble.state.2069746584~` [vs]
- `/var/lib/pebble/default/.pebble.state.2091081881~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.211072544~` [vs]
- `/var/lib/pebble/default/.pebble.state.2127463351~` [vs]
- `/var/lib/pebble/default/.pebble.state.2155508006~` [vs]
- `/var/lib/pebble/default/.pebble.state.2171739927~` [vs]
- `/var/lib/pebble/default/.pebble.state.2249170892~` [vs]
- `/var/lib/pebble/default/.pebble.state.2260444874~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2262915684~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2263478332~` [vs]
- `/var/lib/pebble/default/.pebble.state.2324819239~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2357077360~` [vs]
- `/var/lib/pebble/default/.pebble.state.2385852277~` [vs]
- `/var/lib/pebble/default/.pebble.state.2429805383~` [vs]
- `/var/lib/pebble/default/.pebble.state.2434127263~` [vs]
- `/var/lib/pebble/default/.pebble.state.2465330755~` [vs]
- `/var/lib/pebble/default/.pebble.state.2508927419~` [vs]
- `/var/lib/pebble/default/.pebble.state.252374860~` [vs]
- `/var/lib/pebble/default/.pebble.state.2535388844~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2557780257~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2567351660~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2576442114~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2581555524~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2613540123~` [vs]
- `/var/lib/pebble/default/.pebble.state.2643309022~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2645834903~` [vs]
- `/var/lib/pebble/default/.pebble.state.266003490~` [vs]
- `/var/lib/pebble/default/.pebble.state.266700058~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.267659735~` [vs]
- `/var/lib/pebble/default/.pebble.state.2680476737~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2704890920~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.2723098265~` [vs]
- `/var/lib/pebble/default/.pebble.state.2733789517~` [vs]
- `/var/lib/pebble/default/.pebble.state.2738991223~` [vs]
- `/var/lib/pebble/default/.pebble.state.2743364810~` [vs]
- `/var/lib/pebble/default/.pebble.state.2768617908~` [vs]
- `/var/lib/pebble/default/.pebble.state.2798121295~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.281046121~` [vs]
- `/var/lib/pebble/default/.pebble.state.2882148559~` [vs]
- `/var/lib/pebble/default/.pebble.state.2890141360~` [vs]
- `/var/lib/pebble/default/.pebble.state.2900358976~` [vs]
- `/var/lib/pebble/default/.pebble.state.2957925189~` [vs]
- `/var/lib/pebble/default/.pebble.state.2962333054~` [vs]
- `/var/lib/pebble/default/.pebble.state.2967099880~` [vs]
- `/var/lib/pebble/default/.pebble.state.2979409240~` [vs]
- `/var/lib/pebble/default/.pebble.state.3007336210~` [vs]
- `/var/lib/pebble/default/.pebble.state.3057322075~` [vs]
- `/var/lib/pebble/default/.pebble.state.3081445472~` [vs]
- `/var/lib/pebble/default/.pebble.state.3100051477~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3104166447~` [vs]
- `/var/lib/pebble/default/.pebble.state.3116168231~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3136159405~` [vs]
- `/var/lib/pebble/default/.pebble.state.3156711048~` [vs]
- `/var/lib/pebble/default/.pebble.state.3165510651~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.31815963~` [vs]
- `/var/lib/pebble/default/.pebble.state.3201847895~` [vs]
- `/var/lib/pebble/default/.pebble.state.3246614598~` [vs]
- `/var/lib/pebble/default/.pebble.state.3265421655~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3283907417~` [vs]
- `/var/lib/pebble/default/.pebble.state.3347306057~` [vs]
- `/var/lib/pebble/default/.pebble.state.3349890445~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3431440724~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3461816048~` [vs]
- `/var/lib/pebble/default/.pebble.state.3496386779~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3574295672~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3587870173~` [vs]
- `/var/lib/pebble/default/.pebble.state.3590519053~` [vs]
- `/var/lib/pebble/default/.pebble.state.359594577~` [vs]
- `/var/lib/pebble/default/.pebble.state.3644539818~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3672893391~` [vs]
- `/var/lib/pebble/default/.pebble.state.3738509137~` [vs]
- `/var/lib/pebble/default/.pebble.state.3777947688~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3819872244~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3839981410~` [vs]
- `/var/lib/pebble/default/.pebble.state.3872718659~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.387493268~` [vs]
- `/var/lib/pebble/default/.pebble.state.3888053893~` [vs]
- `/var/lib/pebble/default/.pebble.state.3928341351~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.3933223259~` [vs]
- `/var/lib/pebble/default/.pebble.state.3942890178~` [vs]
- `/var/lib/pebble/default/.pebble.state.3961209426~` [vs]
- `/var/lib/pebble/default/.pebble.state.397640071~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4023188131~` [vs]
- `/var/lib/pebble/default/.pebble.state.4035630499~` [vs]
- `/var/lib/pebble/default/.pebble.state.4047113952~` [vs]
- `/var/lib/pebble/default/.pebble.state.4060154063~` [vs]
- `/var/lib/pebble/default/.pebble.state.4067796583~` [vs]
- `/var/lib/pebble/default/.pebble.state.4150403956~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4164909172~` [vs]
- `/var/lib/pebble/default/.pebble.state.4169578193~` [vs]
- `/var/lib/pebble/default/.pebble.state.4188812530~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.4228783584~` [vs]
- `/var/lib/pebble/default/.pebble.state.4259301760~` [vs]
- `/var/lib/pebble/default/.pebble.state.4289552426~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.435424873~` [vs]
- `/var/lib/pebble/default/.pebble.state.481870393~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.554756277~` [vs]
- `/var/lib/pebble/default/.pebble.state.558887795~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.576236076~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.594428083~` [vs]
- `/var/lib/pebble/default/.pebble.state.618640273~` [vs]
- `/var/lib/pebble/default/.pebble.state.623811767~` [vs]
- `/var/lib/pebble/default/.pebble.state.627685670~` [vs]
- `/var/lib/pebble/default/.pebble.state.635357556~` [vs]
- `/var/lib/pebble/default/.pebble.state.711621765~` [vs]
- `/var/lib/pebble/default/.pebble.state.721628114~` [vs]
- `/var/lib/pebble/default/.pebble.state.730748287~` [vs]
- `/var/lib/pebble/default/.pebble.state.762840996~` [broadcom]
- `/var/lib/pebble/default/.pebble.state.774180910~` [vs]
- `/var/lib/pebble/default/.pebble.state.785033823~` [vs]
- `/var/lib/pebble/default/.pebble.state.832080958~` [vs]
- `/var/lib/pebble/default/.pebble.state.871217076~` [vs]
- `/var/run/nat` [broadcom,vs]
- `/var/warmboot/nat/nat_entries.dump` [broadcom,vs]

## Missing libraries (NEEDED but not found in rootfs)

- `?libteam.so.5 (needed by /usr/bin/teamsyncd)`
- `?libteamdctl.so.0 (needed by /usr/bin/teamsyncd, /usr/bin/tlm_teamd)`

## Diff against /home/yan.jiang@canonical.com/repos/sonic-buildimage/dockers/docker-nat/rockcraft.yaml

Unused (in recipe, no evidence): bridge-utils, iproute2, iputils-ping, jq, libdaemon0, libdbus-1-3, libnl-cli-3-200, libprotobuf32t64, libwrap0, net-tools, python3, python3-cffi-backend, python3-redis, python3-venv, python3-yaml, redis-tools

Used but not in recipe (came in as Depends): base-files, bash, coreutils-from-uutils, dash, gnu-coreutils, grep, libacl1, libattr1, libblkid1, libbsd0, libc-bin, libc6, libcom-err2, libestr0, libexpat1, libfastjson4, libffi8, libgcc-s1, libgmp10, libgnutls30t64, libgssapi-krb5-2, libhogweed6t64, libidn2-0, libk5crypto3, libkeyutils1, libkrb5-3, libkrb5support0, libmd0, libmnl0, libmount1, libnetfilter-conntrack3, libnettle8t64, libnfnetlink0, libnftnl11, libnl-3-200, libnl-nf-3-200, libnl-route-3-200, libnorm1t64, libp11-kit0, libpcre2-8-0, libpgm-5.3-0t64, libproc2-0, libpython3.14-minimal, librelp0, libselinux1, libsodium23, libssl3t64, libstdc++6, libsystemd0, libtasn1-6, libtinfo6, libunistring5, libuuid1, libxtables12, libzstd1, mount, netbase, procps, python3-minimal, python3.14-minimal, rust-coreutils, sysvinit-utils, util-linux, zlib1g
