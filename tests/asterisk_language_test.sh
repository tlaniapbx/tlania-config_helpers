#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# T3-13: tlania-change-language escribe defaultlanguage en asterisk.conf, pero Asterisk solo lee
# ese valor al arrancar y «amportal a r» no lo relee. Verifica que el comando pida a Asterisk
# reiniciarse cuando no haya llamadas, y solo si el idioma en ejecución es otro. Asterisk se simula.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
fails=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fails=$((fails+1)); fi; }

script=$here/tlania-change-language
sed -n '/^function apply_asterisk_language/,/^}/p' "$script" > "$w/funcs.sh"
check "script defines apply_asterisk_language" "[ -s '$w/funcs.sh' ]"
check "main section applies the language after the reload" \
    "tail -n 5 '$script' | tr '\n' ' ' | grep -q 'reload_amportal apply_asterisk_language'"
. "$w/funcs.sh" 2>/dev/null

# asterisk simulado: responde «core show settings» con $FAKE_LANG y anota cada orden
mkdir "$w/bin"
cat > "$w/bin/asterisk" <<'MOCK'
#!/bin/bash
echo "$*" >> "$FAKE_LOG"
[ -n "${FAKE_DOWN:-}" ] && { echo "Unable to connect to remote asterisk"; exit 1; }
case "$*" in
    "-rx core show settings") printf '  Verbosity:                   0\n  Default language:            %s\n' "$FAKE_LANG" ;;
esac
MOCK
chmod +x "$w/bin/asterisk"
PATH=$w/bin:$PATH
export FAKE_LOG=$w/log FAKE_LANG FAKE_DOWN=

run() { : > "$FAKE_LOG"; out=$(apply_asterisk_language 2>&1); rc=$?; }

selLang=en; FAKE_LANG=es; run
check "running language differs: restart when convenient is requested" "grep -qx -- '-rx core restart when convenient' '$FAKE_LOG'"
check "the user is told Asterisk will restart" "grep -qi 'restart' <<< \"\$out\""
check "returns 0" "[ $rc -eq 0 ]"

selLang=es; FAKE_LANG=es; run
check "same language: no restart" "! grep -q restart '$FAKE_LOG'"
check "same language: silent" "[ -z \"\$out\" ]"

selLang=pt_BR; FAKE_LANG=pt_BR; run
check "pt_BR already running: no restart" "! grep -q restart '$FAKE_LOG'"

FAKE_DOWN=1; selLang=en; FAKE_LANG=es; run
check "Asterisk not running: no restart requested" "! grep -q restart '$FAKE_LOG'"
check "Asterisk not running: returns 0" "[ $rc -eq 0 ]"

[ $fails -eq 0 ] && echo "ALL PASS" || echo "$fails FAILED"
exit $fails
