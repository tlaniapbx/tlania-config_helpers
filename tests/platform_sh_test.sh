#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # pass/fail nunca fallan; el $( ) literal es la entrada de la prueba
# Gemela en shell de la capa de plataforma: platform/platform.sh (instalado como
# /usr/share/tlania/platform.sh por tlania-config-helpers), cargado con source
# por los auxiliares de root. Comprueba platform_get / platform_unit / platform_pkg_installed /
# platform_pkg_version y platform_file_ok (la regla de propiedad de root, llamada con un
# euid simulado para no necesitar root). Solo POSIX sh: se ejecuta con dash y con bash.
# Uso: sh tests/platform_sh_test.sh
top=$(cd "$(dirname "$0")/.." && pwd)
PSH=$top/platform/platform.sh
DATA=$top/platform/platform.d/debian13.conf
EL10=$top/tests/fixtures/platform.d/test-el10.conf
fails=0
pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1${2:+ ($2)}"; fails=$((fails + 1)); }
eq() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "got '$2', want '$3'"; fi; }

if [ ! -f "$PSH" ]; then
    fail "platform.sh exists"
    echo "$fails check(s) failed"; exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# ejecuta una línea de comandos con platform.sh cargado y el archivo de datos $1
run() { f=$1; shift; TLANIA_PLATFORM_FILE=$f sh -c '. "$0"; "$@"' "$PSH" "$@"; }

eq "platform_get unit.apache" "$(run "$DATA" platform_get unit.apache)" apache2
eq "platform_get dir.php_sessions" "$(run "$DATA" platform_get dir.php_sessions)" /var/lib/php/session-asterisk
eq "platform_unit apache" "$(run "$DATA" platform_unit apache)" apache2.service
eq "platform_unit mariadb" "$(run "$DATA" platform_unit mariadb)" mariadb.service
eq "EL10 fixture: platform_unit apache" "$(run "$EL10" platform_unit apache)" httpd.service

# clave desconocida: sale con 2, la clave se nombra en stderr, nada en stdout
out=$(run "$DATA" platform_get unit.nosuchthing 2>"$tmp/err"); rc=$?
eq "unknown key exits 2" "$rc" 2
eq "unknown key prints nothing on stdout" "$out" ""
grep -q 'unit.nosuchthing' "$tmp/err" && pass "unknown key is named on stderr" || fail "unknown key is named on stderr" "$(cat "$tmp/err")"
run "$DATA" platform_unit nosuchthing >/dev/null 2>"$tmp/err"; rc=$?
eq "platform_unit of an unknown name exits 2" "$rc" 2
grep -q 'unit.nosuchthing' "$tmp/err" && pass "platform_unit names the key" || fail "platform_unit names the key"

# valor vacío, línea mal formada, clave inválida, clave duplicada, archivo inexistente: errores (sale con 2)
printf 'unit.empty=\nunit.full=x\n' > "$tmp/empty.conf"
run "$tmp/empty.conf" platform_get unit.empty >/dev/null 2>"$tmp/err"; rc=$?
eq "empty value exits 2" "$rc" 2
grep -q 'unit.empty' "$tmp/err" && pass "empty value names the key" || fail "empty value names the key"
eq "a full key next to an empty one still resolves" "$(run "$tmp/empty.conf" platform_get unit.full)" x
printf 'no equals sign\nunit.a=1\n' > "$tmp/malformed.conf"
printf 'bad key=1\n' > "$tmp/badkey.conf"
printf 'a.b=1\na.b=2\n' > "$tmp/dup.conf"
for n in malformed badkey dup; do
    run "$tmp/$n.conf" platform_get unit.a >/dev/null 2>&1; rc=$?
    eq "a $n file is refused (exit 2)" "$rc" 2
done
run "$tmp/nosuchfile.conf" platform_get unit.apache >/dev/null 2>&1; rc=$?
eq "a missing data file exits 2" "$rc" 2

# el archivo de datos es dato: un valor con sintaxis de shell se devuelve tal cual, nada se ejecuta
printf 'x.cmd=$(touch %s/pwned) `touch %s/pwned2`; touch %s/pwned3\n' "$tmp" "$tmp" "$tmp" > "$tmp/inject.conf"
v=$(run "$tmp/inject.conf" platform_get x.cmd)
eq "shell syntax in a value is returned verbatim" "$v" "\$(touch $tmp/pwned) \`touch $tmp/pwned2\`; touch $tmp/pwned3"
[ ! -e "$tmp/pwned" ] && [ ! -e "$tmp/pwned2" ] && [ ! -e "$tmp/pwned3" ] && pass "no command in a value runs" || fail "no command in a value runs"

# regla de propiedad de root, con un euid simulado
cp "$DATA" "$tmp/mode.conf"
for m in 664 646 666; do
    chmod "$m" "$tmp/mode.conf"
    run "$DATA" platform_file_ok "$tmp/mode.conf" 0 2>"$tmp/err"; rc=$?
    [ "$rc" -ne 0 ] && grep -q writable "$tmp/err" && pass "mode $m refused when euid is 0" || fail "mode $m refused when euid is 0" "rc=$rc"
done
chmod 644 "$tmp/mode.conf"
me=$(id -u)
if [ "$me" -ne 0 ]; then
    run "$DATA" platform_file_ok "$tmp/mode.conf" 0 2>"$tmp/err"; rc=$?
    [ "$rc" -ne 0 ] && grep -q root "$tmp/err" && pass "file not owned by root refused when euid is 0" || fail "file not owned by root refused when euid is 0"
    run "$DATA" platform_file_ok "$tmp/mode.conf" "$me"; eq "the same file is accepted for its owner" "$?" 0
fi
if [ -f /etc/os-release ] && [ "$(stat -L -c %u /etc/os-release)" = 0 ]; then
    run "$DATA" platform_file_ok /etc/os-release 0; eq "a root-owned 0644 file is accepted when euid is 0" "$?" 0
fi

# las consultas de paquetes pasan por bin.pkg_query con la CLI de dpkg-query y el mapa pkg.*
mkdir "$tmp/bin"
cat > "$tmp/bin/dpkg-query" <<'EOF'
#!/bin/sh
# stub: registra su argv; tlaniapbx instalado 5.0.0.7, tlania-security no instalado
echo "$*" >> "${0%/bin/dpkg-query}/calls"
pkg=$(eval echo "\${$#}")
case "$pkg" in
    tlaniapbx) case "$*" in *Status*) echo installed ;; *) echo 5.0.0.7 ;; esac ;;
    tlania-half) case "$*" in *Status*) echo config-files ;; *) echo 1.0 ;; esac ;;
    *) echo "dpkg-query: no packages found matching $pkg" >&2; exit 1 ;;
esac
EOF
chmod 755 "$tmp/bin/dpkg-query"
sed "s#^bin.pkg_query=.*#bin.pkg_query=$tmp/bin/dpkg-query#" "$DATA" > "$tmp/pkg.conf"
run "$tmp/pkg.conf" platform_pkg_installed tlaniaPBX; eq "platform_pkg_installed tlaniaPBX (mapped to tlaniapbx)" "$?" 0
grep -q -- '-W' "$tmp/calls" && grep -q ' tlaniapbx$' "$tmp/calls" && pass "the query used dpkg-query -W on the mapped name" || fail "the query used dpkg-query -W on the mapped name" "$(cat "$tmp/calls")"
run "$tmp/pkg.conf" platform_pkg_installed tlania-security 2>/dev/null; rc=$?
eq "a package that is not installed returns 1" "$rc" 1
run "$tmp/pkg.conf" platform_pkg_installed tlania-half 2>/dev/null; rc=$?
eq "a removed package with config files left is not installed" "$rc" 1
eq "platform_pkg_version tlaniaPBX" "$(run "$tmp/pkg.conf" platform_pkg_version tlaniaPBX)" 5.0.0.7
out=$(run "$tmp/pkg.conf" platform_pkg_version tlania-security 2>/dev/null); rc=$?
eq "platform_pkg_version of a missing package prints nothing" "$out" ""
eq "platform_pkg_version of a missing package returns 1" "$rc" 1
run "$tmp/pkg.conf" platform_pkg_installed '-x' >/dev/null 2>&1; rc=$?
eq "a package name starting with - is refused (exit 2)" "$rc" 2

# la clave se compara tal cual (sin procesar escapes de awk) y debe tener forma de clave
out=$(run "$DATA" platform_get 'unit\056apache' 2>"$tmp/err"); rc=$?
eq "platform_get 'unit\\056apache' exits 2" "$rc" 2
eq "platform_get 'unit\\056apache' prints nothing" "$out" ""
for k in 'a b' 'unit.apache;x' 'a/b' 'é'; do
    run "$DATA" platform_get "$k" >/dev/null 2>"$tmp/err"; rc=$?
    [ "$rc" = 2 ] && grep -q 'invalid key' "$tmp/err" && pass "an invalid key is refused: '$k'" || fail "an invalid key is refused: '$k'" "rc=$rc $(cat "$tmp/err")"
done

# un CR antes del salto de línea es el fin de línea; cualquier otro queda en el valor
printf 'crlf.key=1\r\ncr2.key=1\r\r\nlf.key=1\n' > "$tmp/cr.conf"
eq "a CRLF line: the CR is the line ending" "$(run "$tmp/cr.conf" platform_get crlf.key)" 1
eq "a line ending in CR CR LF keeps one CR in the value" "$(run "$tmp/cr.conf" platform_get cr2.key | od -An -c | tr -s ' ')" " 1 \r \n"
printf 'a=1\n\r\r\n' > "$tmp/crcr.conf"
run "$tmp/crcr.conf" platform_get a >/dev/null 2>&1; rc=$?
eq "a line of two CRs is malformed (not blank)" "$rc" 2

# un nombre de paquete se mapea a sí mismo solo cuando pkg.NOMBRE no está en un archivo de datos legible,
# seguro y bien formado; cualquier otro fallo sale con 2
eq "_platform_pkg_name of an absent key is the name itself" "$(run "$DATA" _platform_pkg_name tlania-security)" tlania-security
eq "_platform_pkg_name of a mapped name" "$(run "$DATA" _platform_pkg_name tlaniaPBX)" tlaniapbx
eq "_platform_pkg_name of a name with + (never a key) is the name itself" "$(run "$DATA" _platform_pkg_name libstdc++6)" libstdc++6
for n in malformed nosuchfile; do
    out=$(run "$tmp/$n.conf" _platform_pkg_name tlania-security 2>"$tmp/err"); rc=$?
    eq "_platform_pkg_name with a $n data file exits 2" "$rc" 2
    eq "_platform_pkg_name with a $n data file prints no name" "$out" ""
done
printf 'pkg.empty=\n' > "$tmp/pkgempty.conf"
run "$tmp/pkgempty.conf" _platform_pkg_name empty >/dev/null 2>&1; rc=$?
eq "_platform_pkg_name of an empty pkg.NAME exits 2" "$rc" 2

# como root solo se lee el archivo de datos instalado; TLANIA_PLATFORM_FILE se ignora
# (el euid se simula con _platform_data_file; la ejecución como root más abajo lo demuestra de verdad)
eq "_platform_data_file for euid 0 ignores TLANIA_PLATFORM_FILE" \
    "$(TLANIA_PLATFORM_FILE=$tmp/other.conf sh -c '. "$0"; _platform_data_file 0' "$PSH")" /usr/share/tlania/platform.d/debian13.conf
eq "_platform_data_file for another euid honours TLANIA_PLATFORM_FILE" \
    "$(TLANIA_PLATFORM_FILE=$tmp/other.conf sh -c '. "$0"; _platform_data_file 1000' "$PSH")" "$tmp/other.conf"
eq "_platform_data_file without TLANIA_PLATFORM_FILE is the installed file" \
    "$(env -u TLANIA_PLATFORM_FILE sh -c '. "$0"; _platform_data_file 1000' "$PSH")" /usr/share/tlania/platform.d/debian13.conf
eq "PLATFORM_DEFAULT_FILE from the environment changes nothing" \
    "$(PLATFORM_DEFAULT_FILE=$tmp/other.conf sh -c '. "$0"; _platform_data_file 0' "$PSH")" /usr/share/tlania/platform.d/debian13.conf
# los casos de root (TLANIA_PLATFORM_FILE ignorado, un solo descriptor) están en platform_sh_root_test.sh

echo
[ $fails -eq 0 ] && echo "all checks passed" || { echo "$fails check(s) failed"; exit 1; }
