#!/system/bin/sh
# Remove only obsolete, explicitly owned Aurelis/Astralis LMKD hooks.
# ATHENA replaces neither these scripts nor their property policy.

if ! grep -q ' /data ' /proc/mounts; then
    mount /data 2>/dev/null
fi

if ! grep -q ' /data ' /proc/mounts; then
    echo "ATHENA cleanup: /data unavailable; legacy hooks left untouched."
    exit 0
fi

remove_owned_hook() {
    path="$1"
    marker="$2"
    if [ -f "$path" ] && grep -Fq "$marker" "$path"; then
        rm -f "$path" && echo "ATHENA cleanup: removed owned legacy hook $path."
    fi
}

remove_owned_hook "/data/adb/post-fs-data.d/astralis-lmkd.sh" "Managed by Astralis AnyKernel3"
remove_owned_hook "/data/adb/post-fs-data.d/aurelis-lmkd.sh" "Managed by Aurelis Nocturn AnyKernel3"

exit 0
