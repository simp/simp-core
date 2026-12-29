Summary: SIMP Full Install
Name: simp
Version: 7.0.0~beta.1
Release: 1%{?dist}
License: Apache License, Version 2.0
Group: Applications/System

Buildroot: %{_tmppath}/%{name}-%{version}-%{release}-buildroot
Buildarch: noarch
Recommends: httpd >= 2.2

# These 2 lines are required for upgrades from simp-6.1.0 to simp-6.2+.
# Otherwise, we will have conflicting, derived dependencies caused by obsolete
# pupmod-simp-activemq and pupmod-simp-mcollective packages.
# pupmod-simp-activemq and pupmod-simp-mcollective were erroneously required by
# simp-6.1.0, even though they did not work in simp-6.1.0 and have been
# effectively abandoned by their authors.
Obsoletes: pupmod-simp-activemq <= 4.0.1
Obsoletes: pupmod-simp-mcollective <= 3.0.0

# Required for upgrades to SIMP 6.4+
Obsoletes: pupmod-simp-simpcat <= 6.0.3

# Required for upgrades to SIMP 7.0.0: ntpd has been archived and
# replaced by chrony.
Obsoletes: pupmod-simp-ntpd <= 6.12.1

# Required for upgrades to SIMP 7.0.0: puppetlabs/puppetdb is replaced by
# puppet/openvoxdb.
Obsoletes: pupmod-puppetlabs-puppetdb <= 9.0.0

# Core SIMP Requirements
# BEGIN GENERATED core: run `bundle exec rake simp_spec:update`; do not edit by hand
Requires: pupmod-puppet-augeasproviders_core >= 5.0.0
Recommends: pupmod-puppet-augeasproviders_core < 6.0.0
Requires: pupmod-puppet-augeasproviders_grub >= 6.0.1
Recommends: pupmod-puppet-augeasproviders_grub < 7.0.0
Requires: pupmod-puppet-augeasproviders_ssh >= 8.0.0
Recommends: pupmod-puppet-augeasproviders_ssh < 9.0.0
Requires: pupmod-puppet-augeasproviders_sysctl >= 4.1.0
Recommends: pupmod-puppet-augeasproviders_sysctl < 5.0.0
Requires: pupmod-puppet-chrony >= 6.0.0
Recommends: pupmod-puppet-chrony < 7.0.0
Requires: pupmod-puppet-firewalld >= 6.2.0
Recommends: pupmod-puppet-firewalld < 7.0.0
Requires: pupmod-puppet-kmod >= 5.1.0
Recommends: pupmod-puppet-kmod < 6.0.0
Requires: pupmod-puppet-nsswitch >= 4.0.0
Recommends: pupmod-puppet-nsswitch < 5.0.0
Requires: pupmod-puppet-openvoxdb >= 9.5.0
Recommends: pupmod-puppet-openvoxdb < 10.0.0
Requires: pupmod-puppet-systemd >= 11.1.0
Recommends: pupmod-puppet-systemd < 12.0.0
Requires: pupmod-puppet-yum >= 8.5.2
Recommends: pupmod-puppet-yum < 9.0.0
Requires: pupmod-puppetlabs-apache >= 13.6.0
Recommends: pupmod-puppetlabs-apache < 14.0.0
Requires: pupmod-puppetlabs-concat >= 10.1.0
Recommends: pupmod-puppetlabs-concat < 11.0.0
Requires: pupmod-puppetlabs-hocon >= 3.0.0
Recommends: pupmod-puppetlabs-hocon < 4.0.0
Requires: pupmod-puppetlabs-inifile >= 6.6.1
Recommends: pupmod-puppetlabs-inifile < 7.0.0
Requires: pupmod-puppetlabs-motd >= 8.1.1
Recommends: pupmod-puppetlabs-motd < 9.0.0
Requires: pupmod-puppetlabs-postgresql >= 10.9.0
Recommends: pupmod-puppetlabs-postgresql < 11.0.0
Requires: pupmod-puppetlabs-puppet_authorization >= 2.0.0
Recommends: pupmod-puppetlabs-puppet_authorization < 3.0.0
Requires: pupmod-puppetlabs-stdlib >= 10.2.0
Recommends: pupmod-puppetlabs-stdlib < 11.0.0
Requires: pupmod-saz-timezone >= 7.0.0
Recommends: pupmod-saz-timezone < 9.0.0
Requires: pupmod-simp-acpid >= 2.1.0
Recommends: pupmod-simp-acpid < 3.0.0
Requires: pupmod-simp-aide >= 9.1.4
Recommends: pupmod-simp-aide < 10.0.0
Requires: pupmod-simp-at >= 2.1.0
Recommends: pupmod-simp-at < 3.0.0
Requires: pupmod-simp-auditd >= 11.4.1
Recommends: pupmod-simp-auditd < 12.0.0
Requires: pupmod-simp-clamav >= 7.2.1
Recommends: pupmod-simp-clamav < 8.0.0
Requires: pupmod-simp-compliance_engine >= 2.0.0
Recommends: pupmod-simp-compliance_engine < 3.0.0
Requires: pupmod-simp-cron >= 2.1.0
Recommends: pupmod-simp-cron < 3.0.0
Requires: pupmod-simp-crypto_policy >= 4.0.0
Recommends: pupmod-simp-crypto_policy < 5.0.0
Requires: pupmod-simp-deferred_resources >= 1.1.0
Recommends: pupmod-simp-deferred_resources < 2.0.0
Requires: pupmod-simp-dhcp >= 8.1.3
Recommends: pupmod-simp-dhcp < 9.0.0
Requires: pupmod-simp-ds389 >= 2.1.2
Recommends: pupmod-simp-ds389 < 3.0.0
Requires: pupmod-simp-fips >= 2.1.1
Recommends: pupmod-simp-fips < 3.0.0
Requires: pupmod-simp-gpasswd >= 2.2.1
Recommends: pupmod-simp-gpasswd < 3.0.0
Requires: pupmod-simp-iptables >= 10.0.0
Recommends: pupmod-simp-iptables < 11.0.0
Requires: pupmod-simp-issue >= 1.1.0
Recommends: pupmod-simp-issue < 2.0.0
Requires: pupmod-simp-logrotate >= 7.2.0
Recommends: pupmod-simp-logrotate < 8.0.0
Requires: pupmod-simp-named >= 7.2.0
Recommends: pupmod-simp-named < 8.0.0
Requires: pupmod-simp-oddjob >= 3.1.0
Recommends: pupmod-simp-oddjob < 4.0.0
Requires: pupmod-simp-pam >= 9.8.0
Recommends: pupmod-simp-pam < 10.0.0
Requires: pupmod-simp-pki >= 7.1.0
Recommends: pupmod-simp-pki < 8.0.0
Requires: pupmod-simp-polkit >= 7.1.0
Recommends: pupmod-simp-polkit < 8.0.0
Requires: pupmod-simp-postfix >= 7.3.0
Recommends: pupmod-simp-postfix < 8.0.0
Requires: pupmod-simp-pupmod >= 13.2.1
Recommends: pupmod-simp-pupmod < 14.0.0
Requires: pupmod-simp-resolv >= 1.1.0
Recommends: pupmod-simp-resolv < 2.0.0
Requires: pupmod-simp-rngd >= 0.3.0
Recommends: pupmod-simp-rngd < 1.0.0
Requires: pupmod-simp-rsync >= 8.2.2
Recommends: pupmod-simp-rsync < 9.0.0
Requires: pupmod-simp-rsyslog >= 11.0.1
Recommends: pupmod-simp-rsyslog < 12.0.0
Requires: pupmod-simp-selinux >= 5.0.0
Recommends: pupmod-simp-selinux < 6.0.0
Requires: pupmod-simp-simp >= 15.0.0
Recommends: pupmod-simp-simp < 16.0.0
Requires: pupmod-simp-simp_apache >= 10.1.1
Recommends: pupmod-simp-simp_apache < 11.0.0
Requires: pupmod-simp-simp_banners >= 1.1.0
Recommends: pupmod-simp-simp_banners < 2.0.0
Requires: pupmod-simp-simp_ds389 >= 2.1.0
Recommends: pupmod-simp-simp_ds389 < 3.0.0
Requires: pupmod-simp-simp_firewalld >= 3.1.2
Recommends: pupmod-simp-simp_firewalld < 4.0.0
Requires: pupmod-simp-simp_options >= 3.2.0
Recommends: pupmod-simp-simp_options < 4.0.0
Requires: pupmod-simp-simp_rsyslog >= 1.2.0
Recommends: pupmod-simp-simp_rsyslog < 2.0.0
Requires: pupmod-simp-simpkv >= 1.1.0
Recommends: pupmod-simp-simpkv < 2.0.0
Requires: pupmod-simp-simplib >= 7.2.4
Recommends: pupmod-simp-simplib < 8.0.0
Requires: pupmod-simp-ssh >= 12.1.0
Recommends: pupmod-simp-ssh < 13.0.0
Requires: pupmod-simp-sssd >= 11.3.0
Recommends: pupmod-simp-sssd < 12.0.0
Requires: pupmod-simp-stunnel >= 11.0.0
Recommends: pupmod-simp-stunnel < 12.0.0
Requires: pupmod-simp-sudo >= 7.1.2
Recommends: pupmod-simp-sudo < 8.0.0
Requires: pupmod-simp-svckill >= 5.2.2
Recommends: pupmod-simp-svckill < 6.0.0
Requires: pupmod-simp-swap >= 1.1.0
Recommends: pupmod-simp-swap < 2.0.0
Requires: pupmod-simp-tftpboot >= 9.0.0
Recommends: pupmod-simp-tftpboot < 10.0.0
Requires: pupmod-simp-tlog >= 1.1.1
Recommends: pupmod-simp-tlog < 2.0.0
Requires: pupmod-simp-useradd >= 5.0.0
Recommends: pupmod-simp-useradd < 6.0.0
Requires: pupmod-simp-vox_selinux >= 6.1.0
Recommends: pupmod-simp-vox_selinux < 7.0.0
# END GENERATED core
# BEGIN GENERATED tooling: run `bundle exec rake simp_spec:update`; do not edit by hand
Recommends: rubygem-simp-cli >= 8.1.1, rubygem-simp-cli < 9.0.0
Recommends: rubygem-simp-cli-doc >= 8.1.1, rubygem-simp-cli-doc < 9.0.0
Recommends: simp-adapter >= 2.3.1, simp-adapter < 3.0.0
Recommends: simp-environment-skeleton >= 8.2.0, simp-environment-skeleton < 9.0.0
Recommends: simp-gpgkeys >= 5.0.0, simp-gpgkeys < 6.0.0
Recommends: simp-rsync-skeleton >= 7.2.0, simp-rsync-skeleton < 8.0.0
Recommends: simp-selinux-policy >= 1.2.0, simp-selinux-policy < 2.0.0
Recommends: simp-utils >= 6.10.0, simp-utils < 7.0.0
Recommends: simp-vendored-r10k >= 5.0.3, simp-vendored-r10k < 6.0.0
# END GENERATED tooling

# SIMP Extras
%package extras
Summary: Extra Packages for SIMP
License: Apache-2.0

# These 7 lines are required for upgrades from simp-6.[1-3].X to simp-6.4+.
# Otherwise, we will have conflicting, derived dependencies caused by obsolete
# ELG-related packages.
Obsoletes: pupmod-elastic-elasticsearch <= 5.5.0
Obsoletes: pupmod-elastic-logstash <= 5.3.0
Obsoletes: pupmod-simp-simp_elasticsearch <= 5.0.5
Obsoletes: pupmod-simp-simp_logstash <= 5.0.2
Obsoletes: pupmod-richardc-datacat <= 0.6.2
Obsoletes: pupmod-puppet-grafana <= 4.1.1
Obsoletes: pupmod-simp-simp_grafana <= 1.0.6
Obsoletes: pupmod-simp-site < 3
#  These lines are required for upgrades from 6.4.0 to 6.5.0
#  because these packages have out of date requirements.
Obsoletes:  pupmod-puppetlabs-docker  <= 3.5.0
Obsoletes:  pupmod-simp-simp_docker  <= 0.2.1
Obsoletes:  pupmod-simp-journald   <= 1.1.0

#  These lines are required for upgrades from 6.5.0 to 6.6.0
#  because these packages have out of date requirements.
Obsoletes: pupmod-simp-simp_bolt <= 0.3.0
Obsoletes: pupmod-simp-simp_pki_service <= 0.3.1

#  These lines are required for upgrades from 6.6.0 to 7.0.0
#  because these packages have been archived or dropped from the release.
Obsoletes: pupmod-puppetlabs-translate <= 2.1.0
Obsoletes: pupmod-simp-chkrootkit <= 0.6.0
Obsoletes: pupmod-simp-hirs_provisioner <= 0.5.1
Obsoletes: pupmod-simp-incron <= 0.11.0
Obsoletes: pupmod-simp-network <= 6.7.0
Obsoletes: pupmod-simp-rkhunter <= 0.5.0
Obsoletes: pupmod-simp-simp_ipa <= 0.4.2
Obsoletes: pupmod-simp-simp_openldap <= 6.11.1
Obsoletes: pupmod-simp-sudosh <= 6.5.0
Obsoletes: pupmod-simp-tcpwrappers <= 6.5.0
Obsoletes: pupmod-simp-tpm <= 3.5.3
Obsoletes: pupmod-simp-xinetd <= 4.8.2
Obsoletes: pupmod-treydock-kdump <= 1.0.0

# BEGIN GENERATED extras: run `bundle exec rake simp_spec:update`; do not edit by hand
Requires: simp-adapter >= 2.3.1
Recommends: simp-adapter < 3.0.0
Requires: pupmod-ayohrling-local_security_policy >= 2.2.0
Requires: pupmod-fervid-auditpol >= 1.0.1
Requires: pupmod-ipcrm-registry_acl >= 0.2.1
Requires: pupmod-puppet-augeasproviders_shellvar >= 7.0.0
Requires: pupmod-puppet-authselect >= 2.0.0
Requires: pupmod-puppet-extlib >= 8.5.0
Requires: pupmod-puppet-gitlab >= 11.1.0
Requires: pupmod-puppet-posix_acl >= 4.0.0
Requires: pupmod-puppet-snmp >= 8.1.0
Requires: pupmod-puppet-windows_firewall >= 6.0.0
Requires: pupmod-puppet-windowsfeature >= 5.0.0
Requires: pupmod-puppetlabs-acl >= 6.0.0
Requires: pupmod-puppetlabs-augeas_core >= 2.1.0
Requires: pupmod-puppetlabs-dism >= 1.3.1
Requires: pupmod-puppetlabs-java >= 12.2.0
Requires: pupmod-puppetlabs-mount_core >= 2.1.0
Requires: pupmod-puppetlabs-powershell >= 6.2.0
Requires: pupmod-puppetlabs-pwshlib >= 2.1.2
Requires: pupmod-puppetlabs-registry >= 6.0.0
Requires: pupmod-puppetlabs-ruby_task_helper >= 1.1.0
Requires: pupmod-saz-locales >= 5.0.0
Requires: pupmod-sicura-sicura >= 2.0.4
Requires: pupmod-sicura-simp_enterprise_el >= 3.4.1
Requires: pupmod-sicura-simp_enterprise_el_disa >= 3.3.12
Requires: pupmod-sicura-simp_enterprise_windows_disa >= 3.0.8
Requires: pupmod-sicura-simp_windows >= 3.0.5
Requires: pupmod-simp-autofs >= 8.2.0
Requires: pupmod-simp-dconf >= 3.1.0
Requires: pupmod-simp-freeradius >= 9.1.2
Requires: pupmod-simp-gdm >= 8.2.1
Requires: pupmod-simp-gnome >= 10.1.0
Requires: pupmod-simp-ima >= 1.2.0
Requires: pupmod-simp-krb5 >= 9.0.0
Requires: pupmod-simp-libreswan >= 5.3.0
Requires: pupmod-simp-libvirt >= 6.1.2
Requires: pupmod-simp-mate >= 2.1.0
Requires: pupmod-simp-mozilla >= 6.1.0
Requires: pupmod-simp-nfs >= 9.0.3
Requires: pupmod-simp-nm >= 0.5.0
Requires: pupmod-simp-oath >= 1.1.0
Requires: pupmod-simp-openscap >= 7.1.1
Requires: pupmod-simp-simp_gitlab >= 1.2.5
Requires: pupmod-simp-simp_grub >= 2.2.0
Requires: pupmod-simp-simp_nfs >= 2.1.1
Requires: pupmod-simp-simp_snmpd >= 5.0.0
Requires: pupmod-simp-tpm2 >= 1.1.0
Requires: pupmod-simp-tuned >= 1.1.0
Requires: pupmod-simp-vnc >= 9.0.1
Requires: pupmod-simp-vsftpd >= 10.0.2
Requires: pupmod-simp-x2go >= 1.1.0
# END GENERATED extras

# The following line ensures the OBE pupmod-electrical-file_concat
# package is removed when the simp-extras package is upgraded from
# 6.0.0 or 6.1.0.
Obsoletes: pupmod-electrical-file_concat <= 1.0.1-2016

# The following line ensures the OBE pupmod-simp-dirtycow
# package is removed when the simp-extras package is upgraded from
# 6.[2-3].X to 6.4+
Obsoletes: pupmod-simp-dirtycow <= 1.0.4

%description
Metapackage for installing everything needed for a full SIMP system

%description extras
Metapackage for installing all 'extra' packages that are enhancements to SIMP but not
part of the supported core.

Unlike the main 'simp' require packages. Packages required by this RPM do not
have an upper bound to restrict breaking changes on a given distribution.

%prep

%build

%install
mkdir -p %{buildroot}%{_sysconfdir}/simp
echo "%{version}-%{release}" | sed -e 's/%{dist}//' > %{buildroot}%{_sysconfdir}/simp/simp.version
chmod u=rwX,g=rX,o=rX -R %{buildroot}%{_sysconfdir}/simp

%clean
[ "%{buildroot}" != "/" ] && rm -rf %{buildroot}

%files
%defattr(-,root,root,-)
%{_sysconfdir}/simp/simp.version

%files extras

%post
# Post installation stuff
export PATH=/opt/puppetlabs/bin:/opt/puppetlabs/puppet/bin:$PATH

puppet_confdir=`puppet config print confdir`

if [ -f "${puppet_confdir}/autosign.conf" ]; then
  chmod 644 "${puppet_confdir}/autosign.conf"
fi

%postun
# Post uninstall stuff

%changelog
* Tue Dec 22 2026 Steven Pritchard <steve@sicura.us> - 7.0.0~beta.1-1
- Replaced puppetlabs/puppetdb with puppet/openvoxdb 9.5.0. Rename Hiera keys
  under puppetdb:: to openvoxdb::. The simp package obsoletes
  pupmod-puppetlabs-puppetdb, which would otherwise block upgrades from
  SIMP 6.6.0
- Updated the component versions from Puppetfile.pinned and metadata.json
  - simp/simp 15.0.0: simp::puppetdb uses puppet/openvoxdb and requires
    OpenVox 8.19.0 or later, simp::puppetdb::postgres_version sets the
    PostgreSQL version, and simp::yum::repo::local_simp manages the
    repositories that the SIMP 7 ISO and kickstarts lay out
  - simp/simp_snmpd 5.0.0: a bare include only installs net-snmp; the
    simp:defaults profile restores the earlier behavior, except that MD5
    and DES are no longer accepted
  - simp/stunnel 11.0.0: tunnels follow the system crypto policy and can use
    TLS 1.3 unless ciphers or versions are set, and stunnel::haveged is
    removed
  - simp/simp_apache 10.1.1: accepts TLS 1.3 by default, the MPM tuning
    parameters take effect, and htaccess stores salted SHA-512 hashes and
    rejects MD5 hashes
  - simp/nfs 9.0.3 and simp/rsync 8.2.2: allow simp/stunnel 11
  - simp/vsftpd 10.0.2: documentation only
  - simp-environment-skeleton 8.2.0: installs OpenVoxDB's PostgreSQL from the
    OS module stream on EL8 and EL9

* Thu Dec 17 2026 Hazel Caballero <hazel@sicura.us> - 7.0.0~alpha.4-1
- Updated the component versions from Puppetfile.pinned and metadata.json
  - simp/ssh 12.1.0: the system crypto policy decides the ssh client's
    ciphers and MACs, and the simp:defaults profile adds the SIMP-SSH crypto
    sub-policy
  - simp/krb5 9.0.0: a bare include only installs the client packages; the
    simp:defaults profile restores the earlier behavior
  - simp/useradd 5.0.0: the simp:defaults profile no longer manages
    /etc/securetty, and chpasswd no longer hangs on EL10
  - simp/pupmod 13.2.1: the simp:defaults profile no longer lists CBC cipher
    suites for puppetserver
  - simp/pam 9.8.0: can keep an existing authselect profile, and can restrict
    root console logins to the ttys in /etc/securetty
  - simp/sssd 11.3.0: no longer writes ipa_enable_dns_sites, which SSSD
    rejects on EL9.8 and EL10.2
  - simp/libreswan 5.3.0: the simp:defaults profile follows
    simp_options::firewall instead of always adding firewall rules
  - simp/simp_grub 2.2.0: warns when simp_grub::password overrides a GRUB
    password set by the OS installer or grub2-setpassword
  - simp/simp 13.0.2 and simp/simp_gitlab 1.2.5: allow simp/ssh 12, and
    simp/simp allows simp/useradd 5
  - rubygem-simp-cli 8.1.1: simp config rejects the placeholder hostname
    puppet.change.me, and keeps an existing GRUB password by default
  - simp-environment-skeleton 8.1.0: compliance_engine::enforcement lists set
    in common.yaml or for a host are added to simp:defaults instead of
    replacing it
- Removed simp/simp_authselect from simp-extras; simp/pam covers what it did

* Mon Dec 14 2026 Hazel Caballero <hazel@sicura.us> - 7.0.0~alpha.3-1
- Updated the component versions from Puppetfile.pinned and metadata.json
  - simp/rngd 0.3.0: no longer reports a change on every Puppet run where
    the OS's rngd unit refuses to start (FIPS mode on EL9 and EL10)
  - simp/pupmod 13.2.0: the simp:defaults profile no longer fetches the
    OpenVox release package from yum.voxpupuli.org on every Puppet run
  - simp-rsync-skeleton 7.2.0: adds the AlmaLinux, OracleLinux and Rocky
    rsync trees
  - simp/ssh 11.0.3: restarts sshd when an ssh::server::conf setting changes
  - simp/simp_snmpd 4.1.0 and puppet/snmp 8.1.0: DES privacy is rejected
    where net-snmp does not support it (EL9 and later), and AES-256 privacy
    works with SHA and MD5 authentication
  - rubygem-simp-cli 8.1.0: simp config sets up the network interface
    with pupmod-simp-nm instead of the archived pupmod-simp-network, and
    simp bootstrap fails when the final agent run gets no catalog

* Wed Dec 09 2026 Steven Pritchard <steve@sicura.us> - 7.0.0~alpha.2-1
- Updated the component versions from Puppetfile.pinned and metadata.json
  - simp-gpgkeys 5.0.0: replaces the PostgreSQL 9.4 key with the current
    PGDG key, and drops the Puppet keys in favor of the OpenVox key
  - simp/simp 13.0.0: the local SIMP repositories use the OpenVox and
    current PGDG keys
  - simp/crypto_policy 4.0.0, simp/selinux 5.0.0
  - simp/aide 9.1.4, simp/clamav 7.2.1, simp/dhcp 8.1.3, simp/ds389 2.1.2,
    simp/fips 2.1.1, simp/simp_apache 9.2.2, simp/simplib 7.2.4

* Sun Dec 06 2026 Steven Pritchard <steve@sicura.us> - 7.0.0~alpha.1-1
- Updated the list of provided components for SIMP 7.0.0 (EL8/9/10 on
  OpenVox 9), from Puppetfile.pinned and metadata.json
  - Additions:
    - simp:
      - simp/compliance_engine
      - simp/rngd
    - simp-extras:
      - ayohrling/local_security_policy
      - fervid/auditpol
      - ipcrm/registry_acl
      - puppet/augeasproviders_shellvar
      - puppet/authselect
      - puppet/extlib
      - puppet/windows_firewall
      - puppet/windowsfeature
      - puppetlabs/acl
      - puppetlabs/augeas_core
      - puppetlabs/dism
      - puppetlabs/mount_core
      - puppetlabs/powershell
      - puppetlabs/pwshlib
      - puppetlabs/registry
      - sicura/sicura
      - sicura/simp_enterprise_el
      - sicura/simp_enterprise_el_disa
      - sicura/simp_enterprise_windows_disa
      - sicura/simp_windows
      - simp/nm
      - simp/simp_authselect
  - Removals:
    - simp:
      - simp/haveged (deprecated in favor of simp/rngd)
      - simp/ntpd (archived; replaced by puppet/chrony)
      - simp/compliance_markup (replaced by simp/compliance_engine)
    - simp-extras:
      - puppetlabs/translate
      - treydock/kdump
  - Replacements:
    - herculesteam/augeasproviders_* have been replaced by
      puppet/augeasproviders_*
    - onyxpoint/gpasswd has been replaced by simp/gpasswd
    - trlinkin/nsswitch has been replaced by puppet/nsswitch
- Updated versions of provided components. Each core component is
  required at its pinned version or later, and recommended below its next
  major version, so a newer major version of a module can be installed
- Obsolete pupmod-simp-ntpd, pupmod-puppetlabs-translate and
  pupmod-treydock-kdump so that upgrades remove them
- Removed the EL7-only Requires branches
- Removed the recommendation of lsb, which EL9 and EL10 don't ship

* Wed Apr 12 2023 Mike Riddle <mike@sicura.com> - 6.6.0-2
- Now including perl appropriately in the el 8 rlease

* Fri May 13 2022 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.6.0-1
- Updated the list of provided components
  - Additions:
    - simp/ds389
    - simp/simp_ds389
  - Removals:
    - simp/simp_bolt
    - simp/simp_pki_service
  - Replacements:
    - aboe/chrony has been replaced by puppet/chrony
    - camptocamp/kmod has been replaced by puppet/kmod
- Updated versions of provided components
- Removed the dependency on facter
- Removed the dependency on createrepo
- Removed the obsolete code in 'post' that worked on the Updates yum repo
- Removed simp/upstart since EL6 is no longer supported

* Wed May 11 2022 Chris Tessmer <chris.tessmer@onyxpoint.com> - 6.6.0-1
- Removed:
  - pupmod-puppetlabs-mysql

* Thu Apr 29 2021 Jeanne Greulich <jeanne.greulich@onyxpoint.com> - 6.6.0-1
- Updated the kickstart files for EL7 ISO to copy the SIMP repo into
  OS specific directories.  It will be installed into
  /var/www/yum/SIMP/<osfamily>/<os version>/<arch> and a link will be created
  from the full version to the major version.
- Updated repo_detect.sh to set up the simp repository to match the above changes.
- Removed the CentOS 6 build files.
- Update the EL8 kickstart file with comment about changes needed for UEFI boot.

* Thu Nov 12 2020 Jeanne Greulich <jeanne.greulich@onyxpoint.com> - 6.5.0-1
- Add the following modules back in to 6.5.0 as they have been updated:
  - pupmod-simp-simp_gitlab
  - pupmod-simp-simp_snmpd

* Wed Oct 14 2020 Chris Tessmer <chris.tessmer@onyxpoint.com> - 6.5.0-ALPHA
- Disable all internet-based CentOS repos in EL8 kickstart template
- Re-enable `fips=1` in the EL8 kickstart template bootloader
- Minor fixes & formatting updates to EL8 kickstart template

* Tue Oct 06 2020 Jeanne Greulich <jeanne.greulich@onyxpoint.com> - 6.5.0-ALPHA
- Add obsolete messages for pupmod rpms in simp-extras that were not
  updated for 6.5.0 and will cause depencancy issues when upgrading.
- updated the dependency versions
- removed the following package dependencies from extras:
  - pupmod-puppetlabs-docker
  - pupmod-simp-docker
  - pupmod-puppet-gitlab
  - pupmod-simp-simp_gitlab
  - pupmod-simp-simp_snmpd
- add firewalld and chrony to the Puppetfile and simp.spec file
- update the version of simplib required.
- This is just the start, more updates will be needed before creation of
  an iso and full tests will work.
- removed unused augeasproviders package dependencies from simp:
  - pupmod-herculesteam-augeasproviders_apache
  - pupmod-herculesteam-augeasproviders_mounttab
  - pupmod-herculesteam-augeasproviders_nagios
  - pupmod-herculesteam-augeasproviders_pam
  - pupmod-herculesteam-augeasproviders_postgresql
  - pupmod-herculesteam-augeasproviders_puppet
  - pupmod-herculesteam-augeasproviders_shellvar
- added the following package dependencies to simp:
  - pupmod-simp-crypto_policy
  - pupmod-simp-simpkv
- moved pupmod-simp-tuned package dependency from simp to extras

* Thu Jul 09 2020 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.5.0-ALPHA
- Add pupmod-simp-simp_firewalld to the core package list

* Mon Jul 01 2019 Jeanne Greulich <jeanne.greulich@onyxpoint.com> - 6.4.0-0
- update puppetfile and spec file with 6.4.0 RC release versions.

* Thu May 02 2019 Liz Nemsick <lnemsick.simp@gmail.com> - 6.4.0-0
- Added the following to the simp-extras package
  - pupmod-simp-oath
  - pupmod-simp-simp_grub
  - pupmod-simp-simp_bolt
- Updated package versions
- Moved pupmod-puppetlabs-java from simp to simp-extras, as it is not
  required by any other packages in the simp package
- Replaced pupmod-cristifalcas-journald with pupmod-simp-journald.
  The SIMP org has assumed ownership of this project.
- Replaced pupmod-razorsedge-snmp with pupmod-puppet-snmp.
  The Vox Pupuli org has assumed ownership of this project.
- Replaced pupmod-simp-timezone with pupmod-saz-timezone.
- Replaced pupmod-vshn-gitlab with pupmod-puppet-gitlab.
  The Vox Pupuli org has assumed ownership of this project.
- Added the following to simp
  - pupmod-simp-rkhunter
- Added the following to simp-extras
  - pupmod-puppetlabs-ruby_task_helper
  - pupmod-simp-freeradius
  - pupmod-simp-hirs_provisioner
- Removed the following from simp-extras because the
  versions supported are EOL
  - pupmod-elastic-elasticsearch
  - pupmod-elastic-logstash
  - pupmod-simp-simp_elasticsearch
  - pupmod-simp-simp_logstash
  - pupmod-richardc-datacat
  - pupmod-puppet-grafana
  - pupmod-simp-simp_grafana
- Removed OBE pupmod-simp-dirtycow from simp-extras

* Wed Apr 24 2019 Jim Anderson <thesemicolons@protonmail.com> - 6.4.0-0
- Added message if 'simp_opt == prompt' where the user is directed to the
  documentation for partition requirements and prompted to remember to create a
  /boot partition.

* Fri Apr 19 2019 Chris Tessmer <chris.tessmer@onyxpoint.com> - 6.4.0-0
- Removed obsolete `hiera_update` logic from RPM %post section

* Mon Apr 01 2019 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.4.0-0
- Added pupmod-puppet-posix_acl to the simp-extras package
- Removed the following from the simp package
  - pupmod-simp-simpcat:  The module has been deprecated and all uses of
    it within SIMP modules have been replaced with concat.
  - pupmod-simp-site: Delivery of this module skeleton is longer relevant
    with the move to local Git repositories for SIMP-packaged puppet
    modules.
  - Obsolete pupmod-simp-site so that it is no longer installed and is removed
    on upgrade to 6.4.0

* Tue Mar 26 2019 Joseph Sharkey <shark.bruhaha@gmail.com> - 6.4.0-0
- Replaced pupmod-simp-systemd with pupmod-camptocamp-systemd.
  Ownership of this project has reverted to the Camptocamp org.

* Fri Feb 01 2019 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.3.2-0
- Updated the following packages to address bug fixes. See the Changelog for
  relevant information.
  - pupmod-simp-incron
  - pupmod-simp-pupmod
  - pupmod-simp-simplib
  - pupmod-simp-sssd
  - pupmod-simp-stunnel

* Sun Nov 11 2018 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.3.0-0
- Updated package versions for the latest release
- Moved the following to simp-extras
  - pupmod-richardc-datacat
  - pupmod-simp-autofs
  - pupmod-simp-krb5
  - pupmod-simp-ima
  - pupmod-simp-network
  - pupmod-simp-nfs
  - pupmod-simp-tpm
  - pupmod-simp-tpm2

* Fri Oct 05 2018 Liz Nemsick <lnemsick.simp@gmail.com> - 6.3.0-0
- Add the following dependencies to the simp package
  - pupmod-simp-deferred_resources
  - pupmod-simp-ima
  - pupmod-simp-simp_banners
  - pupmod-simp-tlog
  - pupmod-simp-tpm2
  - pupmod-simp-vox_selinux
- Add the following dependencies to the simp-extras package
  - pupmod-simp-mate
  - pupmod-simp-simp_pki_service
  - pupmod-simp-x2go

*  Fri Sep 28 2018 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.2.0-0
- Update final dependencies for 6.2.0
- Fix paths to configuration files
- Remove the pupmod-puppetlabs-java_ks dependency from the simp package
- Add of the following dependencies to the simp package:
  - pupmod-simp-systemd dependency
  - pupmod-puppetlabs-mount_providers
- Remove the following dependencies from the simp-extras package:
  - pupmod-simp-jenkins
  - pupmod-simp-mcafee
- Add the following dependencies to the simp-extras package:
  - pupmod-puppetlabs-docker
  - pupmod-puppetlabs-translate
  - pupmod-simp-dconf
  - pupmod-simp-dirtycow
  - pupmod-simp-simp_docker
  - pupmod-simp-simp_ipa
- Update the pupmod-simp-simplib version due to a bug that potentially
  permanently breaks the puppetserver configuration

* Thu Mar 15 2018 Liz Nemsick <lnemsick.simp@gmail.com> - 6.2.0-0
- Obsolete pupmod-electrical-file_concat in simp-extras package
- Obsolete pupmod-simp-activemq and pupmod-simp-mcollective in
  simp package
- Update versions of numerous dependencies of both simp and simp-extras
  packages.*
- Move pupmod-puppet-yum from simp-extras package to simp packages, as
  required by pupmod-simp-tpm

* Wed Oct 04 2017 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.1.0-0
- Removed pupmod-herculesteam-augeasproviders_base as a SIMP dependency
- Removed the 'dist' from the /etc/simp/simp.version file

* Tue Sep 26 2017 Jeanne Greulich <jeanne.greulich@onyxpoint.com> - 6.1.0-0
- update puppetserver to 2.8.0-1
- updated packages.yaml to pull puppet 4.10.6 rpms.
- change diskdetect.sh kickstart file to use ext4 instead of xfs
- add simp_snmp, simp_nfs and update augeasproviders_grub

* Wed Aug 23 2017 Liz Nemsick <lnemsick.simp@gmail.com> - 6.1.0-0
- 6.1.0-RC1 prep

* Thu May 25 2017 Nick Markowski <nmarkowski@keywcorp.com> - 6.0.2-0
- Removed core module binford2k-node_encrypt.  There are issues with
  the module and we don't currently use it anywhere in core.

* Thu May 04 2017 Nick Miller <nick.miller@onyxpoint.com> - 6.0.2-0
- Added core module binford2k-node_encrypt

* Mon Apr 10 2017 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.0.1-0
- 6.0.1-RC1 Prep
- Fixed the generation of the simp-extras package

* Mon Apr 10 2017 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.0.0-0
- 6.0.0-0 Final Release

* Thu Mar 16 2017 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.0.0-RC1
- RC1 Release of SIMP

* Thu Mar 16 2017 Liz Nemsick <lnemsick.simp@gmail.com> - 6.0.0-RC1
- Only run hiera_upgrade in %post if both simp environment and hiera_upgrade
  exist

* Wed Mar 01 2017 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.0.0-RC1
- Added the dist flag to the release due to distribution specific logic
- This is required due to automatic distribution-specific requirements that end
  up bound to the simp RPM

* Fri Feb 17 2017 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.0.0-Beta
- Cut release of 6.0.0-Beta

* Thu Feb 16 2017 Liz Nemsick <lnemsick.simp@gmail.com> - 6.0.0-Beta
- Ensure puppet and facter are in $PATH during post install

* Tue Jan 10 2017 Jeanne Greulich <jeanne.greulich@onyxpoint.com> - 6.0.0-Beta
- Updated to release -0
- Upgraded to Puppet 4.8.2
- Updated required version of simp modules

* Tue Oct 25 2016 Nick Miller <nick.miller@onyxpoint.com> - 6.0.0-Alpha
- Added i_version mount option to non-/var and non-/tmp partitions for IMA
  measuring

* Mon Sep 12 2016 Trevor Vaughan <tvaughan@onyxpoint.com> - 6.0.0-Alpha
- Alpha work for the 6.0.0 release
  - Restructuring the RPM build sequence

* Tue Sep 06 2016 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.2.0-0
- Release of 5.2.0-0
  - Numerous bug fixes and enhancements, see the Changelog
  - This *is* a breaking change, but centered around non-core modules,
    particularly NFS

* Sat Mar 26 2016 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.1.0-3
- Release 5.1.0-3

* Fri Dec 04 2015 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.1.0-2
- Update to properly include the dependencies in the main simp RPM

* Fri Dec 04 2015 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.1.0-1
- Included missing documentation updates
- Fixed the simp-bootstrap version update which missed the common -> simplib
  transition.

* Thu Nov 26 2015 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.1.0-0
- Upgraded to Hiera 3 from Puppet Labs
- Incorporated a migration script for updating from the old simp-hiera
- Replaced facter calls to 'lsb*' with 'operatingsystem*' in the 'post' section
  of the RPM

* Tue Sep 29 2015 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.1.0-RC1
- Bump for RC1
- FIPS mode now fully active out of the box!

* Tue Apr 28 2015 Nick Markowski <nmarkowski@kewycorp.com> - 5.1.0-Beta
- Incorporated new simp-config! Deleted old simp config. Pkg rake task
  now accepts multiple spec files in build/; will determine which spec
  file to use based on chroot.  Pkg.rake will now add all rpms built
  by a spec file to autorequires, not just one of them.

* Thu Mar 26 2015 Jacob Gingrich <jgingrich@onyxpoint.com> - 5.1.0-Beta
- Updated to facter 2.4.

* Tue Feb 17 2015 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.1.0-Alpha
- Now enforce a reasonable password policy immediately after build from the DVD
- Changed puppet-server requirement to puppetserver for the new Clojure-based
  Puppet server.
- Added migration scripts to assist in the upgrade of an existing system to the
  new version support Puppet environments.
- See the Changelog for critical documentation on upgrading your system.

* Mon Dec 15 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.0.0-2
- Updated to pin facter below 2.3.0 until we can fix all
  integer/string issues.
- Removed all RPMs that were causing conflicts.
- Fixed the apache module race condition that was not allowing puppet
  to compile on systems without apache already installed.
- Verified module functionality for the ELK stack.

* Fri Dec 05 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.0.0-1
- Update to the first release of 5.0.0 patching several bugs
- Updated changelog in regards to GUI and %{_var}/tmp noexec issues
- Added patches for POODLE and Shellshock
- Added GPG keys for RHEL/EPEL/CentOS 7
- Fixed the puppet cron job
- Changed 'splay' to false by default for puppet clients

* Tue Nov 25 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.0.0-0
- Final release of 5.0.0
- There are still some issues to be worked out but most capabilities should
  work properly.
- NOTE: You *must* update to the latest system patches in order to get XWindows
  to work.

* Fri Oct 31 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.0.0-RC1
- First release candidate of 5.0.0.
- Releases now only include modules that have been verified to work.

* Mon Jul 21 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.0.0-Beta
- Updated to use %{_var} instead of /srv for most data.

* Fri Jun 27 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 5.0.0-Alpha
- Added a dependency on the new passenger-service package and removed the
  individual dependencies that that package can handle.
- Incorporating work from John Kellems <jkellems@keywcorp.com> into
  the 5.0/4.1 merge.

* Wed Apr 23 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.1.0-Beta
- Well, we changed all the stuff..
- Doc updates coming in RC1
- Facter 2 was added

* Thu Apr 03 2014 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.1.0-Alpha3
- Third alpha of the 4.1 Series
- More class conversions and bug fixes ported from 4.0.6-1.

* Thu Dec 05 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.1.0-Alpha2
- Second alpha of the 4.1 Series
- Major Additions
  - Puppet 3
  - Hiera (required)
  - Shinken
  - MCollective

* Fri Nov 22 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.6-RC1
- Major changes:
  - Svckill has been ported to a native type
  - Support for OpenStack Grizzly from RDO has been added
  - Beta support for Shinken has been added
  - Support for audispd has been added
  - IPTables was updated to be a great deal more flexible
  - The Passenger temp directory was moved for security reasons
  - Split out the simp-mit and simp-doc RPMs

* Tue Sep 24 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.5-1
- Major changes:
  - Added ability to not automaticaly restart the network
  - Updated to use new passenger temp directory of %{_var}/run/passenger.
  - Updated rsync to default to contimeout instead of I/O timeout.

* Thu Sep 12 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.5-0
- Added support for LogStash, ElasticSearch, and Kibana 3 with
  reasonable security defaults.
- Fixed a critical bug in the iptables::add_all_listen define
- More closely comply with the 'tmp' directory settings of the SSG
- Added support for SELinux
- Removed support for akeys and replaced it with openssh-ldap
- Added kickstart support for OpenStack user-data scripts
- Updated Puppet to handle CVE-2013-3567

* Tue Apr 09 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.4-2
- This release corrects some documentation omissions from the last release.
- Additionally, the code in the %post section checking for running instances of
  passenger was corrected. This means that the httpd service should always
  properly restart.

* Thu Mar 21 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.4-1
- The last release had errors in the permissions on the rsync facl
  file. This release corrects that mistake.

* Tue Mar 12 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.4-0
- Added support for RHEL/CentOS 6.4
- Updated BackupPC to fix CVE-2011-5081
- Updated Puppet to handle CVEs:
    - CVE-2013-1640
    - CVE-2013-1652
    - CVE-2013-1653
    - CVE-2013-1654
    - CVE-2013-1655
    - CVE-2013-2275

* Tue Mar 05 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.3-0
- Fixed a security relevant bug with Apache settings
- Added CGroups support
- Added beta OpenStack support
- See Changelog for more details

* Tue Jan 15 2013 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.3-RC1
- Updated with passenger 3 update support. Added a kludge to the pre
  and post sections to try and get passenger working on upgrade
  without manual intervention.

* Mon Oct 08 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.2-1
- Signed the last batch of RPMs with the wrong key!

* Tue Sep 25 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.2-0
- Final cut for 4.0.2

* Mon Aug 20 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.2-RC2
- Rollup for RC2.
- The documentation has been completely revamped and is now available
  as a PDF at the top level of the DVD.

* Tue Jul 10 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.2-RC1
- Updated many of the base external packages to their latest versions:
  - BackupPC-3.1.0-13
  - augeas-libs-0.10.0-3
  - clamav-0.97.3-3
  - clamav-db-0.97.3-3
  - clamav-devel-0.97.3-3
  - clamav-milter-0.97.3-3
  - clamd-0.97.3-3
  - clamsmtp-1.10-6
  - facter-1.6.10
  - hiera-1.0.0
  - jenkins-1.474-1
  - pdsh-2.28-0
  - pssh-2.3.1-0
  - puppetlabs-stdlib-2.2.1-0
  - rubygem-rack-1.1.3-1
  - rubygems-1.3.7-4
- Updated to the new Puppet Labs release key for Yum.
- Updated Puppet to 2.7.17 to fix the following CVEs:
  - CVE-2012-3864
  - CVE-2012-3865
  - CVE-2012-3866
  - CVE-2012-3867
- First port of the SIMP docs to Publican output!
- Updated OS detection process further to search anaconda.log if
  it cannot be determined in dmesg. Also added %end to %packages,
  %pre, and %post sections for all kickstart files.
- Updated the repodetect script to not assume 'CentOS' by default.
  Also, some hardware fills the dmesg buffer quickly so we now read
  10485760 bytes of the buffer so that we can find the User ID more
  quickly for OS detection.
- Added 'lsb' and 'createrepo' as dependencies.
- 'lsb' is needed since we use a lsb fact in the %post section.
- The %post section now creates a stub 'Updates' repo if it doesn't
  already exist. This fixes an issue where your base repo is actually
  hosted elsewhere.

* Wed May 30 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.2-beta
- Added a file /etc/simp/simp.version that contains the version from
  this RPM for distribution to the clients.
- Added requires for ruby-ldap and rubygem-hiera to simp-mit
- Moved MIT libraries to %{_usr}/share/simp/tests/modules/mit_common
- Updated the PuppetUtils in MIT library to offer more puppet functionality
- Added 'disable_agent' and 'enable_agent' steps to the MIT common
  library.
- Ensure that, when 'puppet agent' needs to run, it is enabled, and
  when 'puppet apply' needs to run, the agent is disabled.

* Fri Mar 16 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.1-0
- Removed all IPv6 blacklisting from the kickstart files since it
  causes issues with bonding.
- Updated documentation to include instructions on what to do if you
  want to build the intial SIMP server from a pre-existing Kickstart
  environment.

* Wed Feb 01 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.1-RC1
- Added documentation for using Ganglia
- Added rpms to support cucumber
- Fixed workstation mode on the DVD
- Added MIT utilities for not stomping on existing puppet runs and for allowing
  a local SSH connection to be active and used across test scenarios.
- Added requirements to the main MIT package.

* Thu Jan 19 2012 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.1-beta
- Added CentOS6.2 support
- Updated to RHEL6.2
- The following packages have been updated:
  - BackupPC
  - perl-Net-FTP-*
  - Ganglia
  - ClamAV
  - MRepo
  - Jenkins

* Wed Dec 21 2011 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.0-0
- Added the 'mit' package to the mix.
- Updated documentation with an upgrade guide for migrating to the new version
  of Puppet.

* Fri Nov 18 2011 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.0-rc3
- Fixed quite a few RC2 bugs.
- Now disable ipv6 properly for RHEL6 in the kickstart files by default.

* Mon Nov 14 2011 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.0-rc2
- Pulled in the gpxe roms from the 'optional' repo for the libvirt module.

* Mon Nov 07 2011 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.0-rc1
- Added Puppet 2.7.7rc1 to fix some issues with directory creation.
- Updated the docs to explain the rationale behind the nightly YUM updates.
- Fixed the puppet client kickstart to point at the client diskdetect file.

* Mon Jul 11 2011 Trevor Vaughan <tvaughan@onyxpoint.com> - 4.0.0-alpha
- First cut.

* Mon Jun 13 2011 Maintenance - 2.0.0-rc1
- Added the DVD build Rakefile to the docs/examples folder.
- Updated the Changelog to note what RHEL release this version is compatible with.
- Updated DVD build docs.

* Sat Jan 22 2011 Maintenance - 2.0.0-beta
- Fixed a few typos in the supplied LDIFs
- Documentation updates
- Added new RPMs to the Ext_RPMs simp-ppolicy-check-password-2.3.43-0.

* Tue Jan 11 2011 Maintenance - 2.0.0-alpha
- Refactored for SIMP-2.0.0-alpha release

* Mon Jan 03 2011 Maintenance 1.3.0-RC1
- First release candidate of 1.3.0
- Added useful LDIFs to %{_usr}/share/doc/simp-<version>/ldifs.

* Wed Jun 23 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.3.0-alpha
- Initial release of 1.3.0
- Documentation is now generated by puppetdoc!
- Modified settings so that users other than root can now see the SIMP
  documentation.

* Fri May 28 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.7-0
- Initial release of 1.2.7

* Tue May 11 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.6-5
- Documentation updates.

* Mon May 10 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.6-4
- Added a 'if' statement to the 'post 'section to preclude inappropriate failure
  messages if httpd can't restart for some reason.

* Tue Apr 27 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.6-3
- Now auto-generating Requires: statements for the modules.

* Mon Apr 26 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.6-2
- Update to the install section of the spec file for new build script
  compatibility

* Wed Mar 17 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.6-1
- Beta release of 1.2.6
- Additional documentation has been added to the docs directory to support
  configuration understanding.
- Now, restart httpd if it's running as well.

* Tue Feb 23 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.5-7
- Final release of 1.2.5

* Fri Feb 05 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.5-0
- Beta release of 1.2.5

* Thu Jan 14 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.4-4
- Final release of 1.2.4

* Wed Jan 06 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.4-2
- Beta release of 1.2.4

* Mon Jan 04 2010 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.4-1
- Alpha release of 1.2.4

* Tue Dec 15 2009 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.3-3
- Beta release of 1.2.3

* Tue Oct 13 2009 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.2
- Fixing one bug in pupmod-common and ensuring that this RPM maintains the
  proper versioning requirements.

* Thu Oct 1 2009 Trevor Vaughan <tvaughan@onyxpoint.com> - 1.2.1
- A few minor fixes but, most notably, the addition of Xwindows, VNC, and Mozilla.
- Note: If upgrading from a pre-1.2 system, check %{prefix}/manifests for
  .rpmnew files and carefully update your system.
