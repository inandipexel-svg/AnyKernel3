#!/system/bin/sh
# Astralis LMKD property reload hook for KernelSU late_start.

MODDIR=${0%/*}
TAG="Astralis-LMKD"
LOG="/system/bin/log"

log_msg() {
    "$LOG" -t "$TAG" "$1"
}

# system.prop is loaded by KernelSU through resetprop during post-fs-data.
# Wait briefly for LMKD before asking the ROM to reload its configuration.
COUNT=0
while [ "$COUNT" -lt 30 ]; do
    STATE="$(getprop init.svc.lmkd)"
    [ "$STATE" = "running" ] && break
    sleep 1
    COUNT=$((COUNT + 1))
done

log_msg "LMKD state: ${STATE:-unknown}"

# Re-trigger the ROM-provided LMKD reinitialization action.
if [ "$STATE" = "running" ]; then
    setprop lmkd.reinit 1
    sleep 1
    log_msg "Requested LMKD reinitialization."
else
    log_msg "LMKD was not running after timeout; reinit was not requested."
fi

# Report the effective property values for diagnosis.
log_msg "swap_free_low_percentage=$(getprop persist.device_config.lmkd_native.swap_free_low_percentage)"
log_msg "psi_partial_stall_ms=$(getprop persist.device_config.lmkd_native.psi_partial_stall_ms)"
log_msg "psi_complete_stall_ms=$(getprop persist.device_config.lmkd_native.psi_complete_stall_ms)"
exit 0
