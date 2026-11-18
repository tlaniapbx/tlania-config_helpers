#!/bin/bash
# issabel-change-language runs as root and hands the language selection over
# in /tmp/ipbx.lang. It used to "source" that file, so any local user could
# plant one and run code as root. Checks the helpers that replace it.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
fails=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fails=$((fails+1)); fi; }

# load only the helper functions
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
