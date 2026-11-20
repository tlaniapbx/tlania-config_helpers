%define modname config_helpers

Summary: Issabel Configuration Helpers
Name:    issabel-config_helpers
Version: 5.0.0
Release: 2
License: GPL
Group:   Applications/System
Source0: issabel-%{modname}-%{version}.tar.gz
BuildRoot: %{_tmppath}/%{modname}-%{version}-root
BuildArch: noarch
#%if 0%{?el7}
#Requires: mysql, mysql-server, dialog
#%else
# MariaDB 11.x streams (e.g. mariadb11.8 on EL10) don't provide the plain
# mariadb/mariadb-server names: require the client binary and the server capability.
Requires: /usr/bin/mysql, (mariadb-server or mariadb-server-any), dialog
#%endif
Requires: sed, grep, dialog
Requires: coreutils
Provides: elastix-config_helpers

%description
This module contains helper scripts for system configuration

%prep
%setup -n %{name}-%{version}

%install
rm -rf $RPM_BUILD_ROOT

mkdir -p $RPM_BUILD_ROOT/usr/bin/
cp issabel-change-language $RPM_BUILD_ROOT/usr/bin/
cp issabel-change-sip $RPM_BUILD_ROOT/usr/bin/

%post

%clean
rm -rf $RPM_BUILD_ROOT

%files
/usr/bin/issabel-change-language
/usr/bin/issabel-change-sip

%changelog
* Wed Nov 18 2026 Evert Daniel Romero Garrido <taniapbx@gmail.com> - 5.0.0-2
- issabel-change-language: parse /tmp/ipbx.lang instead of sourcing it as
  root, trust it only when root-owned and not writable by others, and create
  it with noclobber (any local user could run code as root).
