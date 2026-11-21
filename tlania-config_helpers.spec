%define modname config_helpers

Summary: Tlania Configuration Helpers
Name:    tlania-config_helpers
Version: 5.0.0
Release: 4
License: GPL-3.0-or-later
Group:   Applications/System
Source0: tlania-%{modname}-%{version}.tar.gz
BuildRoot: %{_tmppath}/%{modname}-%{version}-root
BuildArch: noarch
#%if 0%{?el7}
#Requires: mysql, mysql-server, dialog
#%else
# Los streams de MariaDB 11.x (p. ej. mariadb11.8 en EL10) no proveen los nombres
# simples mariadb/mariadb-server: requerir el binario cliente y la capability del servidor.
Requires: /usr/bin/mysql, (mariadb-server or mariadb-server-any), dialog
#%endif
Requires: sed, grep, dialog
Requires: coreutils
Provides: elastix-config_helpers
# Paquete con el nombre anterior (D5): la actualización lo reemplaza
Obsoletes: issabel-config_helpers < 5.0.0-4
Provides: issabel-config_helpers = %{version}-%{release}

%description
This module contains helper scripts for system configuration

%prep
%setup -n %{name}-%{version}

%install
rm -rf $RPM_BUILD_ROOT

mkdir -p $RPM_BUILD_ROOT/usr/bin/
cp tlania-change-language $RPM_BUILD_ROOT/usr/bin/
cp tlania-change-sip $RPM_BUILD_ROOT/usr/bin/

%post

%clean
rm -rf $RPM_BUILD_ROOT

%files
/usr/bin/tlania-change-language
/usr/bin/tlania-change-sip

%changelog
* Sat Nov 21 2026 Evert Daniel Romero Garrido <taniapbx@gmail.com> - 5.0.0-4
- Renamed from issabel-config_helpers; part of Tlania 0.1.0 alpha.

* Sat Nov 21 2026 Evert Daniel Romero Garrido <taniapbx@gmail.com> - 5.0.0-3
- License tag in SPDX form (GPL-3.0-or-later), matching the license texts and source headers.

* Wed Nov 18 2026 Evert Daniel Romero Garrido <taniapbx@gmail.com> - 5.0.0-2
- issabel-change-language: parse /tmp/ipbx.lang instead of sourcing it as
  root, trust it only when root-owned and not writable by others, and create
  it with noclobber (any local user could run code as root).
