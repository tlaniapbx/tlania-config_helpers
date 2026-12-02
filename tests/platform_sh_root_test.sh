#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # pass/fail never fail
# Casos de root de la capa de plataforma en shell (platform/platform.sh, incluida la comprobación de
# clave exacta y de fin de línea). Debe ejecutarse como root (un contenedor o la lista de root de CI); como usuario
# normal imprime SKIP y termina con 0. platform_sh_test.sh cubre todo lo demás como usuario normal.
# - como root se ignora TLANIA_PLATFORM_FILE: solo se lee el archivo de datos instalado;
# - el archivo instalado se comprueba y se lee mediante un único descriptor: un enlace simbólico que
#   alterne entre un archivo de root y uno de un usuario nunca produce el valor del usuario;
# - un archivo instalado inseguro (escribible por todos) es rechazado por platform_get y por el mapa
#   de nombres de paquete (sale con 2, nunca con la identidad).
# El archivo "instalado" se sustituye dentro del proceso: PLATFORM_DEFAULT_FILE se asigna cuando se
# carga platform.sh con source, así que solo el script que lo carga puede cambiarlo, nunca el entorno.
# Uso: sh tests/platform_sh_root_test.sh   (como root)
top=$(cd "$(dirname "$0")/.." && pwd)
PSH=$top/platform/platform.sh
if [ "$(id -u)" -ne 0 ]; then
    echo "SKIP: platform_sh_root_test.sh needs root (run it in a container as root, or list it in .github/ci/asroot)"
    exit 0
fi
fails=0
pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1${2:+ ($2)}"; fails=$((fails + 1)); }
eq() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "got '$2', want '$3'"; fi; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
chmod 755 "$tmp"

printf 'unit.apache=installed-value\npkg.foo=foo-installed\n' > "$tmp/installed.conf"
printf 'unit.apache=override-value\npkg.foo=foo-override\n' > "$tmp/override.conf"
chown 0:0 "$tmp/installed.conf" "$tmp/override.conf"
chmod 644 "$tmp/installed.conf" "$tmp/override.conf"
# ejecuta un comando con platform.sh cargado, $1 como archivo instalado y la sustitución apuntando a otro lado
asroot() { f=$1; shift; TLANIA_PLATFORM_FILE=$tmp/override.conf sh -c '. "$0"; PLATFORM_DEFAULT_FILE=$1; shift; "$@"' "$PSH" "$f" "$@"; }

eq "TLANIA_PLATFORM_FILE (a root-owned 0644 file) is ignored as root" "$(asroot "$tmp/installed.conf" platform_get unit.apache)" installed-value
eq "platform_unit reads the installed file as root" "$(asroot "$tmp/installed.conf" platform_unit apache)" installed-value.service
eq "the package-name map reads the installed file as root" "$(asroot "$tmp/installed.conf" _platform_pkg_name foo)" foo-installed
eq "an absent pkg.NAME is still the identity as root" "$(asroot "$tmp/installed.conf" _platform_pkg_name bar)" bar

chmod 666 "$tmp/installed.conf"
out=$(asroot "$tmp/installed.conf" platform_get unit.apache 2>"$tmp/err"); rc=$?
[ "$rc" = 2 ] && [ -z "$out" ] && grep -q writable "$tmp/err" && pass "a world-writable installed file is refused" || fail "a world-writable installed file is refused" "rc=$rc out=$out"
out=$(asroot "$tmp/installed.conf" _platform_pkg_name tlania-security 2>/dev/null); rc=$?
eq "the package-name map with an unsafe file exits 2 (no identity)" "$rc" 2
eq "the package-name map with an unsafe file prints nothing" "$out" ""
chmod 644 "$tmp/installed.conf"

# un enlace simbólico que alterna entre el archivo de root y el de un usuario: nunca el valor del usuario
user=nobody
if id "$user" >/dev/null 2>&1; then
    printf 'unit.apache=user-value\n' > "$tmp/user.conf"
    chown "$user" "$tmp/user.conf"
    ln -s "$tmp/installed.conf" "$tmp/link"
    ( i=0; while [ $i -lt 20000 ]; do ln -sfn "$tmp/user.conf" "$tmp/link"; ln -sfn "$tmp/installed.conf" "$tmp/link"; i=$((i + 1)); done ) &
    flip=$!
    bad=0; good=0; n=0
    while [ $n -lt 400 ]; do
        v=$(asroot "$tmp/link" platform_get unit.apache 2>/dev/null) || v=refused
        case $v in user-value) bad=$((bad + 1)) ;; installed-value) good=$((good + 1)) ;; esac
        n=$((n + 1))
    done
    kill "$flip" 2>/dev/null; wait "$flip" 2>/dev/null
    eq "a flipping symlink never returns the user's value (400 reads, $good read the root file)" "$bad" 0
else
    echo "SKIP: no user $user for the symlink race"
fi

echo
[ $fails -eq 0 ] && echo "all checks passed" || { echo "$fails check(s) failed"; exit 1; }
