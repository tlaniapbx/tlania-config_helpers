#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Asterisk 24 no tiene chan_sip, así que tlania-change-sip no debe ofrecerlo. PJSIP es el
# único controlador: el script no pregunta nada (sin diálogo radiolist) y asigna a chan_pjsip los puertos
# predeterminados (5060, TLS 5061), conservando 5066/5067 en los ajustes de chan_sip, y luego recarga la central.
# Quien lo invoca (tlania-firstboot tlania-admin-passwords --init) lo ejecuta con la salida estándar hacia /dev/null
# e ignora su estado de salida. Los comandos son stubs en el PATH; TLANIA_CONF apunta a un archivo de prueba.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
fails=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fails=$((fails+1)); fi; }

mkdir "$w/bin"
cat > "$w/bin/asterisk" <<'S'
#!/bin/sh
echo "Asterisk ${STUB_AST:-24.0.0}"
S
cat > "$w/bin/dialog" <<'S'
#!/bin/sh
echo "dialog $*" >> "$STUB_LOG"
case "$*" in *--radiolist*) echo sip ;; esac
exit 0
S
cat > "$w/bin/mysql" <<'S'
#!/bin/sh
echo "mysql $*" >> "$STUB_LOG"
[ -z "${STUB_MYSQL_FAIL:-}" ]
S
cat > "$w/bin/amportal" <<'S'
#!/bin/sh
echo "amportal $*" >> "$STUB_LOG"
exit ${STUB_AMPORTAL_RC:-0}
S
cat > "$w/bin/clear" <<'S'
#!/bin/sh
exit 0
S
chmod +x "$w/bin/"*
printf 'mysqlrootpwd=secret\n' > "$w/tlania.conf"

run() { # extra env assignments...
    : > "$w/log"
    env PATH="$w/bin:$PATH" STUB_LOG="$w/log" TLANIA_CONF="$w/tlania.conf" "$@" \
        bash "$here/tlania-change-sip" > "$w/out" 2>&1 < /dev/null
    rc=$?
}

check "chan_sip is not offered in the script" "! grep -qE '\"chan_sip\"|^[[:space:]]*sip \"' '$here/tlania-change-sip'"

run
check "Asterisk 24: exits 0" "[ $rc -eq 0 ]"
check "Asterisk 24: no driver question (no radiolist)" "! grep -q -- '--radiolist' '$w/log'"
check "PJSIP gets bindport 5060" "grep -q \"pjsipsettings(keyword,data,seq) VALUES('bindport','5060',1)\" '$w/log'"
check "PJSIP gets tlsbindport 5061" "grep -q \"pjsipsettings(keyword,data,seq) VALUES('tlsbindport','5061',1)\" '$w/log'"
check "chan_sip settings keep 5066/5067" "grep -q \"sipsettings(keyword,data,seq) VALUES('bindport','5066',1)\" '$w/log' && grep -q \"sipsettings(keyword,data,seq) VALUES('tlsbindport','5067',1)\" '$w/log'"
check "PBX reloaded with amportal a r" "grep -q '^amportal a r' '$w/log'"

# previous behaviour kept
run STUB_AST=11.25.3
check "Asterisk 11: exits 0 and changes nothing" "[ $rc -eq 0 ] && ! grep -q mysql '$w/log'"
run STUB_MYSQL_FAIL=1
check "database unreachable: exits 1" "[ $rc -eq 1 ] && grep -q 'Cannot connect' '$w/out'"
run STUB_AMPORTAL_RC=1
check "reload failure: exits 3" "[ $rc -eq 3 ]"
printf '\n' > "$w/tlania.conf"
run
check "no MariaDB password: exits 1" "[ $rc -eq 1 ] && ! grep -q 'amportal' '$w/log'"

[ "$fails" -eq 0 ] && echo "ALL PASS" || echo "$fails FAILED"
exit $((fails > 0))
