#!/bin/bash
# KiCad 5 cerca i plugin 3D anche in /usr/lib/<multiarch>/kicad/plugins/3d
# del sistema. Se lì c'è un altro KiCad (per esempio 9), i suoi plugin si
# caricano contro le librerie bundled e falliscono (per esempio
# libwx_gtk3u_core-3.2: undefined symbol g_string_free_and_steal).
# Nascondiamo quella cartella in un namespace di mount; se unshare non è
# disponibile o non è permesso, avviamo KiCad come prima.
HERE=$(dirname "$(readlink -f "${0}")")
MULTIARCH="$1"
shift
EMPTY=$(readlink -f "${HERE}/../lib/${MULTIARCH}/kicad/plugins/3d-empty")
if [ -d "${EMPTY}" ] && command -v unshare >/dev/null 2>&1 && unshare -rm true 2>/dev/null; then
    exec unshare -rm sh -c '
        LD_LIBRARY_PATH= mount --bind "$1" "/usr/lib/$2/kicad/plugins/3d" 2>/dev/null
        shift 2
        exec "$@"
    ' sh "${EMPTY}" "${MULTIARCH}" "$@"
fi
exec "$@"
