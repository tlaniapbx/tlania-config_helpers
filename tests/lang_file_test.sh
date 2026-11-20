#!/bin/bash
# issabel-change-language se ejecuta como root y entrega la selección de idioma
# en /tmp/ipbx.lang. Antes hacía "source" de ese archivo, de modo que cualquier usuario local podía
# plantar uno y ejecutar código como root. Verifica las funciones auxiliares que lo reemplazan.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
fails=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fails=$((fails+1)); fi; }

# cargar solo las funciones auxiliares
sed -n '/^LANGFILE=/,/^# Loads mysql root password/p' "$here/issabel-change-language" > "$w/funcs.sh"
check "script no longer sources the lang file" "! grep -qE 'source[[:space:]]+(/tmp/ipbx.lang|\"?\\\$LANGFILE)' '$here/issabel-change-language'"
. "$w/funcs.sh"
LANGFILE=$w/ipbx.lang

printf 'webLang=$(touch %s/pwned)\nfopLang=es\nipbxLang=es_ES;id\nselLang=es\n' "$w" > "$LANGFILE"
webLang=; fopLang=; ipbxLang=; selLang=
read_selection
check "payload in a value is not executed" "[ ! -e '$w/pwned' ]"
check "value with shell characters is ignored" "[ -z \"\$webLang\" ] && [ -z \"\$ipbxLang\" ]"
check "plain values are read" "[ \"\$fopLang\" = es ] && [ \"\$selLang\" = es ]"

if [ "$(id -u)" -ne 0 ]; then
    check "file owned by a non-root user is not trusted" "! lang_file_trusted"
fi
ln -sf /etc/hostname "$w/link"; LANGFILE=$w/link
check "symlink is not trusted" "! lang_file_trusted"

LANGFILE=$w/new.lang
webLang=es fopLang=es ipbxLang=es_ES selLang=es
write_selection
check "write_selection writes the four keys" "[ \"\$(cut -d= -f1 '$LANGFILE' | paste -sd,)\" = webLang,fopLang,ipbxLang,selLang ]"
check "written file is not group/other writable" "[ -z \"\$(find '$LANGFILE' -perm /022)\" ]"
webLang=; ipbxLang=
read_selection
check "round trip keeps the values" "[ \"\$webLang\" = es ] && [ \"\$ipbxLang\" = es_ES ]"

[ $fails -eq 0 ] && echo "ALL PASS" || echo "$fails FAILED"
exit $fails
