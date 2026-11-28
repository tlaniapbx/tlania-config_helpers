# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Tlania platform layer, shell twin of /usr/share/tlania/libs/TlaniaPlatform.class.php (T14.1).
# Sourced by root helpers:  . /usr/share/tlania/platform.sh
#
#   platform_get KEY               prints the value; unknown or empty key, unreadable, unsafe or
#                                  malformed data file: message on stderr, exit status 2
#   platform_unit NAME             platform_get unit.NAME, plus ".service"
#   platform_pkg_installed NAME    exit 0 when the package (pkg.NAME, else NAME) is installed
#   platform_pkg_version NAME      prints its version; exit 1 when it is not installed
#   platform_file_ok FILE EUID     exit 0 when FILE may be read by a process with that euid
#                                  (as root: owned by root, not group/world-writable)
#
# Data file: /usr/share/tlania/platform.d/debian13.conf. TLANIA_PLATFORM_FILE selects another
# file only when the effective uid is not 0 (tests); as root it is ignored, and the file is
# checked and read through one open descriptor, so it cannot be swapped between the check and
# the read. PLATFORM_DEFAULT_FILE is assigned here, when the file is sourced: the environment
# cannot change it.
# Format: "key=value" lines, "#" comments, blank lines; one CR right before the newline is part
# of the line ending (CRLF), any other CR is data; key and value trimmed of blanks and tabs; a
# value may contain "="; keys match [A-Za-z0-9_.-]+; no quoting, no expansion. The file is read
# with awk as text, never sourced or evaluated. POSIX sh (dash) only.

PLATFORM_DEFAULT_FILE=/usr/share/tlania/platform.d/debian13.conf

platform_file_ok() {
    # $1 file, $2 effective uid the rule applies to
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
    # group- or world-writable: write bit in the group or the other digit of the octal mode
    case "$_pf_mode" in
        *[2367]?|*[2367]) echo "platform: data file $1 is group- or world-writable" >&2; return 2 ;;
    esac
    if [ "$_pf_uid" != 0 ]; then
        echo "platform: data file $1 is not owned by root" >&2
        return 2
    fi
    return 0
}

# data file a process with effective uid $1 reads: as root only the installed one
_platform_data_file() {
    if [ "$1" = 0 ]; then
        printf '%s\n' "$PLATFORM_DEFAULT_FILE"
    else
        printf '%s\n' "${TLANIA_PLATFORM_FILE:-$PLATFORM_DEFAULT_FILE}"
    fi
}

# _platform_lookup KEY: prints the value (exit 0); exit 3, silently, when the key is absent
# from a readable, safe, well-formed data file; exit 2 with a message on stderr on any other
# error.
# Runs in a subshell: descriptor 3 of the caller is left alone.
_platform_lookup() (
    _pf_euid=$(id -u)
    _pf_file=$(_platform_data_file "$_pf_euid")
    platform_file_ok "$_pf_file" "$_pf_euid" || { echo "platform: key '$1' cannot be read" >&2; exit 2; }
    exec 3<"$_pf_file" || { echo "platform: key '$1' cannot be read: cannot open $_pf_file" >&2; exit 2; }
    # the rule again on the open descriptor: this is the file awk reads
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

# package name of a logical name: pkg.NAME when the data file has it, NAME itself when the key
# is absent; an unreadable, unsafe or malformed file (or an empty pkg.NAME) is exit 2
_platform_pkg_name() {
    case "$1" in
        ''|-*|*[!A-Za-z0-9_.+-]*) echo "platform: invalid package name '$1'" >&2; return 2 ;;
    esac
    # a name with "+" is never a key; the data file is still checked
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
    # shellcheck disable=SC2016  # ${...} is a dpkg-query format, not a shell expansion
    [ "$("$_pf_q" -W -f='${db:Status-Status}' -- "$_pf_p" 2>/dev/null)" = installed ]
}

platform_pkg_version() {
    platform_pkg_installed "$1" || return $?
    _pf_p=$(_platform_pkg_name "$1") || return 2
    _pf_q=$(platform_get bin.pkg_query) || return 2
    # shellcheck disable=SC2016  # dpkg-query format
    "$_pf_q" -W -f='${Version}' -- "$_pf_p"
}
