# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Capa de plataforma de Tlania, gemela en shell de /usr/share/tlania/libs/TlaniaPlatform.class.php.
# La cargan con source los auxiliares de root:  . /usr/share/tlania/platform.sh
#
#   platform_get CLAVE             imprime el valor; clave desconocida o vacía, o archivo de datos
#                                  ilegible, inseguro o mal formado: mensaje en stderr, estado de salida 2
#   platform_unit NOMBRE           platform_get unit.NOMBRE, más ".service"
#   platform_pkg_installed NOMBRE  sale con 0 cuando el paquete (pkg.NOMBRE, o NOMBRE) está instalado
#   platform_pkg_version NOMBRE    imprime su versión; sale con 1 cuando no está instalado
#   platform_file_ok ARCHIVO EUID  sale con 0 cuando un proceso con ese euid puede leer ARCHIVO
#                                  (como root: pertenece a root y no es escribible por el grupo ni por otros)
#
# Archivo de datos: /usr/share/tlania/platform.d/debian13.conf. TLANIA_PLATFORM_FILE selecciona otro
# archivo solo cuando el uid efectivo no es 0 (pruebas); como root se ignora, y el archivo se
# comprueba y se lee mediante un único descriptor abierto, de modo que no puede cambiarse entre la
# comprobación y la lectura. PLATFORM_DEFAULT_FILE se asigna aquí, cuando se carga el archivo con
# source: el entorno no puede modificarlo.
# Formato: líneas "clave=valor", comentarios con "#", líneas en blanco; un CR justo antes del salto de
# línea es parte del fin de línea (CRLF), cualquier otro CR es dato; la clave y el valor se recortan de
# espacios y tabuladores; un valor puede contener "="; las claves cumplen [A-Za-z0-9_.-]+; sin comillas
# ni expansión. El archivo se lee con awk como texto, nunca se ejecuta con source ni se evalúa. Solo
# POSIX sh (dash).

PLATFORM_DEFAULT_FILE=/usr/share/tlania/platform.d/debian13.conf

platform_file_ok() {
    # $1 archivo, $2 uid efectivo al que se aplica la regla
    if [ ! -f "$1" ] || [ ! -r "$1" ]; then
        echo "platform: cannot read data file $1" >&2
        return 2
    fi
    [ "$2" = 0 ] || return 0
    _pf_st=$(stat -L -c '%u %a' -- "$1" 2>/dev/null) || {
        echo "platform: cannot stat data file $1" >&2
        return 2
    }
    _pf_uid=${_pf_st%% *}
    _pf_mode=${_pf_st#* }
    # escribible por el grupo o por otros: bit de escritura en el dígito de grupo o de otros del modo octal
    case "$_pf_mode" in
        *[2367]?|*[2367]) echo "platform: data file $1 is group- or world-writable" >&2; return 2 ;;
    esac
    if [ "$_pf_uid" != 0 ]; then
        echo "platform: data file $1 is not owned by root" >&2
        return 2
    fi
    return 0
}

# archivo de datos que lee un proceso con uid efectivo $1: como root, solo el instalado
_platform_data_file() {
    if [ "$1" = 0 ]; then
        printf '%s\n' "$PLATFORM_DEFAULT_FILE"
    else
        printf '%s\n' "${TLANIA_PLATFORM_FILE:-$PLATFORM_DEFAULT_FILE}"
    fi
}

# _platform_lookup CLAVE: imprime el valor (sale con 0); sale con 3, en silencio, cuando la clave no
# está en un archivo de datos legible, seguro y bien formado; sale con 2 y un mensaje en stderr ante
# cualquier otro error.
# Se ejecuta en una subshell: no toca el descriptor 3 de quien la llama.
_platform_lookup() (
    _pf_euid=$(id -u)
    _pf_file=$(_platform_data_file "$_pf_euid")
    platform_file_ok "$_pf_file" "$_pf_euid" || { echo "platform: key '$1' cannot be read" >&2; exit 2; }
    exec 3<"$_pf_file" || { echo "platform: key '$1' cannot be read: cannot open $_pf_file" >&2; exit 2; }
    # se aplica de nuevo la regla sobre el descriptor abierto: este es el archivo que lee awk
    platform_file_ok /dev/fd/3 "$_pf_euid" 2>/dev/null || {
        echo "platform: key '$1' cannot be read: data file $_pf_file changed while it was opened, or /dev/fd is missing" >&2
        exit 2
    }
    _pf_want=$1 _pf_src=$_pf_file awk '
        BEGIN { want = ENVIRON["_pf_want"]; src = ENVIRON["_pf_src"] }
        { sub(/\r$/, "") }
        /^[ \t]*(#|$)/ { next }
        {
            i = index($0, "=")
            if (i == 0) { err = src ":" NR ": malformed line (no =)"; exit }
            k = substr($0, 1, i - 1); v = substr($0, i + 1)
            gsub(/^[ \t]+|[ \t]+$/, "", k); gsub(/^[ \t]+|[ \t]+$/, "", v)
            if (k !~ /^[A-Za-z0-9_.-]+$/) { err = src ":" NR ": invalid key " k; exit }
            if (k in seen) { err = src ":" NR ": duplicate key " k; exit }
            seen[k] = 1
            if (k == want) { val = v; found = 1 }
        }
        END {
            if (err != "") { print "platform: " err > "/dev/stderr"; exit 2 }
            if (!found) exit 3
            if (val == "") { print "platform: key \047" want "\047 is empty (" src ")" > "/dev/stderr"; exit 2 }
            print val
        }' <&3
)

platform_get() {
    if [ $# -ne 1 ] || [ -z "$1" ]; then
        echo "platform: usage: platform_get KEY" >&2
        return 2
    fi
    case "$1" in
        *[!A-Za-z0-9_.-]*) echo "platform: invalid key '$1'" >&2; return 2 ;;
    esac
    _platform_lookup "$1"
    case $? in
        0) return 0 ;;
        3) echo "platform: key '$1' is unknown ($(_platform_data_file "$(id -u)"))" >&2; return 2 ;;
        *) return 2 ;;
    esac
}

platform_unit() {
    _pf_u=$(platform_get "unit.$1") || return 2
    printf '%s.service\n' "$_pf_u"
}

# nombre de paquete de un nombre lógico: pkg.NOMBRE cuando el archivo de datos lo tiene, el propio NOMBRE
# cuando la clave no está; un archivo ilegible, inseguro o mal formado (o un pkg.NOMBRE vacío) sale con 2
_platform_pkg_name() {
    case "$1" in
        ''|-*|*[!A-Za-z0-9_.+-]*) echo "platform: invalid package name '$1'" >&2; return 2 ;;
    esac
    # un nombre con "+" nunca es una clave; el archivo de datos se comprueba de todos modos
    _pf_v=$(_platform_lookup "pkg.$1")
    case $? in
        0) printf '%s\n' "$_pf_v" ;;
        3) printf '%s\n' "$1" ;;
        *) return 2 ;;
    esac
}

platform_pkg_installed() {
    _pf_p=$(_platform_pkg_name "$1") || return 2
    _pf_q=$(platform_get bin.pkg_query) || return 2
    # shellcheck disable=SC2016  # ${...} es un formato de dpkg-query, no una expansión de shell
    [ "$("$_pf_q" -W -f='${db:Status-Status}' -- "$_pf_p" 2>/dev/null)" = installed ]
}

platform_pkg_version() {
    platform_pkg_installed "$1" || return $?
    _pf_p=$(_platform_pkg_name "$1") || return 2
    _pf_q=$(platform_get bin.pkg_query) || return 2
    # shellcheck disable=SC2016  # formato de dpkg-query
    "$_pf_q" -W -f='${Version}' -- "$_pf_p"
}
