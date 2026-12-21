#!/sbin/sh
# Remove only the legacy Astralis LMKD hook installed by the old AnyKernel3 package.

LEGACY_HOOK="/data/adb/post-fs-data.d/astralis-lmkd.sh"

if ! grep -q ' /data ' /proc/mounts; then
    mount /data 2>/dev/null
fi

if ! grep -q ' /data ' /proc/mounts; then
    echo "Aurelis cleanup: /data is unavailable; legacy hook was left untouched."
    exit 0
fi

if [ -f "$LEGACY_HOOK" ]; then
    if grep -q 'Managed by Astralis AnyKernel3' "$LEGACY_HOOK"; then
        rm -f "$LEGACY_HOOK" && echo "Aurelis cleanup: removed legacy Astralis LMKD hook."
    else
        echo "Aurelis cleanup: legacy path is not owned by Astralis; left untouched."
    fi
fi

exit 0
