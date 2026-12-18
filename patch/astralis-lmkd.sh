#!/system/bin/sh
# Managed by Astralis AnyKernel3
# Apply LMKD thresholds transiently through KowSU; do not persist DeviceConfig values.

KERNEL_RELEASE="$(uname -r 2>/dev/null)"
case "$KERNEL_RELEASE" in
    *Astralis*)
        ;;
    "")
        exit 1
        ;;
    *)
        log -t AstralisLMKD "Non-Astralis kernel detected ($KERNEL_RELEASE); removing hook"
        rm -f "$0"
        exit 0
        ;;
esac

KSUD="/data/adb/ksud"
if [ ! -x "$KSUD" ]; then
    log -t AstralisLMKD "KowSU ksud is unavailable; keeping hook for retry"
    exit 1
fi

set_lmk_prop() {
    "$KSUD" resetprop -n "$1" "$2"
}

set_lmk_prop "persist.device_config.lmkd_native.swap_free_low_percentage" "10" || exit 1
set_lmk_prop "persist.device_config.lmkd_native.psi_partial_stall_ms" "700" || exit 1
set_lmk_prop "persist.device_config.lmkd_native.psi_complete_stall_ms" "1000" || exit 1

GETPROP="/system/bin/getprop"
[ "$("$GETPROP" persist.device_config.lmkd_native.swap_free_low_percentage 2>/dev/null)" = "10" ] || exit 1
[ "$("$GETPROP" persist.device_config.lmkd_native.psi_partial_stall_ms 2>/dev/null)" = "700" ] || exit 1
[ "$("$GETPROP" persist.device_config.lmkd_native.psi_complete_stall_ms 2>/dev/null)" = "1000" ] || exit 1

# Ask the running LMKD instance to reload its properties.
 /system/bin/setprop lmkd.reinit 1 || exit 1
log -t AstralisLMKD "Applied transient LMKD thresholds: swap=10%, PSI partial=700ms, complete=1000ms"
exit 0
