#!/sbin/sh
# VAMR capability inventory for AnyKernel3.
# Read-only: this stage must never modify Android partitions or persistent state.

AKHOME="${AKHOME:-/tmp/anykernel}"
WORK="$AKHOME/vamr"
REPORT="$WORK/capabilities.txt"
FILES="$WORK/config-files.txt"
mkdir -p "$WORK" 2>/dev/null || exit 0
: > "$REPORT" || exit 0
: > "$FILES" || exit 0

ui_print() {
    [ -n "$OUTFD" ] || return 0
    [ -e "/proc/self/fd/$OUTFD" ] || return 0
    printf 'ui_print %s\nui_print\n' "$*" >> "/proc/self/fd/$OUTFD"
}

emit() {
    KEY="$1"
    VALUE="$2"
    [ -n "$VALUE" ] || VALUE="unknown"
    printf '%s=%s\n' "$KEY" "$VALUE" >> "$REPORT"
    ui_print "VAMR: $KEY=$VALUE"
}

emit_detail() {
    KEY="$1"
    VALUE="$2"
    [ -n "$VALUE" ] || VALUE="unknown"
    printf '%s=%s\n' "$KEY" "$VALUE" >> "$REPORT"
}

BOOTED_ANDROID=0
if ps -A 2>/dev/null | grep -q '[z]ygote'; then
    BOOTED_ANDROID=1
elif ps 2>/dev/null | grep -q '[z]ygote'; then
    BOOTED_ANDROID=1
fi
if [ "$BOOTED_ANDROID" = "1" ]; then
    OBSERVATION_CONTEXT="booted-android"
else
    OBSERVATION_CONTEXT="recovery-or-installer"
fi
emit "OBSERVATION_CONTEXT" "$OBSERVATION_CONTEXT"
emit "BOOTED_ANDROID_DETECTED" "$BOOTED_ANDROID"

read_prop() {
    PROP="$1"
    VALUE=""
    if [ "$BOOTED_ANDROID" = "1" ] && command -v getprop >/dev/null 2>&1; then
        VALUE="$(getprop "$PROP" 2>/dev/null)"
    fi
    if [ -z "$VALUE" ]; then
        for PROPFILE in /system/build.prop /system_root/system/build.prop /vendor/build.prop /product/build.prop /system_ext/build.prop /odm/build.prop /default.prop; do
            [ -r "$PROPFILE" ] || continue
            VALUE="$(grep -F "$PROP=" "$PROPFILE" 2>/dev/null | tail -n 1 | cut -d= -f2-)"
            [ -n "$VALUE" ] && break
        done
    fi
    printf '%s' "$VALUE"
}

API="$(read_prop ro.build.version.sdk)"
RELEASE="$(read_prop ro.build.version.release)"
FINGERPRINT="$(read_prop ro.build.fingerprint)"
MANUFACTURER="$(read_prop ro.product.manufacturer)"
DEVICE="$(read_prop ro.product.device)"
VENDOR_DEVICE="$(read_prop ro.product.vendor.device)"
VENDOR_PRODUCT_DEVICE="$(read_prop ro.vendor.product.device)"
BUILD_PRODUCT="$(read_prop ro.build.product)"
MODEL="$(read_prop ro.product.model)"
SLOT="$(read_prop ro.boot.slot_suffix)"
if [ -z "$SLOT" ]; then
    SLOT="$(sed -n 's/.*androidboot.slot_suffix=\\([^ ]*\\).*/\\1/p' /proc/cmdline 2>/dev/null)"
fi

emit "SCAN_SCHEMA" "1"
emit "ANDROID_API" "$API"
emit "ANDROID_RELEASE" "$RELEASE"
emit "BUILD_FINGERPRINT" "$FINGERPRINT"
emit "MANUFACTURER" "$MANUFACTURER"
emit "DEVICE" "$DEVICE"
emit "VENDOR_DEVICE" "$VENDOR_DEVICE"
emit "VENDOR_PRODUCT_DEVICE" "$VENDOR_PRODUCT_DEVICE"
emit "BUILD_PRODUCT" "$BUILD_PRODUCT"
emit "MODEL" "$MODEL"
emit "SLOT_SUFFIX" "$SLOT"

CGROUP_V1=0
CGROUP_V2=0
CGROUP_CONTROLLERS=""
CGROUP_MOUNTS="$(grep -E '[[:space:]]cgroup2?[[:space:]]' /proc/mounts 2>/dev/null | tr '\n' ';')"
[ -r /sys/fs/cgroup/cgroup.controllers ] && CGROUP_V2=1
grep -q '[[:space:]]cgroup[[:space:]]' /proc/mounts 2>/dev/null && CGROUP_V1=1
grep -q '[[:space:]]cgroup2[[:space:]]' /proc/mounts 2>/dev/null && CGROUP_V2=1
[ -r /sys/fs/cgroup/cgroup.controllers ] && CGROUP_CONTROLLERS="$(tr '\n' ' ' < /sys/fs/cgroup/cgroup.controllers 2>/dev/null)"
emit "INSTALL_ENV_CGROUP_V1_MOUNTED" "$CGROUP_V1"
emit "INSTALL_ENV_CGROUP_V2_MOUNTED" "$CGROUP_V2"
emit "INSTALL_ENV_CGROUP_V2_CONTROLLERS" "$CGROUP_CONTROLLERS"
emit "INSTALL_ENV_CGROUP_MOUNTS" "$CGROUP_MOUNTS"

FREEZER_V1=0
FREEZER_V2=0
grep '[[:space:]]cgroup[[:space:]]' /proc/mounts 2>/dev/null | grep -q 'freezer' && FREEZER_V1=1
if [ -d /sys/fs/cgroup ]; then
    find /sys/fs/cgroup -maxdepth 4 -name cgroup.freeze -print 2>/dev/null | grep -q . && FREEZER_V2=1
fi
emit "INSTALL_ENV_FREEZER_V1_VISIBLE" "$FREEZER_V1"
emit "INSTALL_ENV_FREEZER_V2_VISIBLE" "$FREEZER_V2"

CONFIG_COUNT=0
for ROOT in /system/etc /system_root/system/etc /vendor/etc /product/etc /system_ext/etc /odm/etc /apex; do
    [ -d "$ROOT" ] || continue
    find "$ROOT" \( -type f -o -type l \) \( -name 'task_profiles*.json' -o -name 'cgroups*.json' \) -print 2>/dev/null >> "$FILES"
done
sort -u "$FILES" -o "$FILES" 2>/dev/null
while IFS= read -r CONFIG; do
    [ -f "$CONFIG" ] || continue
    CONFIG_COUNT=$((CONFIG_COUNT + 1))
    emit_detail "CONFIG_FILE_$CONFIG_COUNT" "$CONFIG"
    PROFILE_HINTS="$(grep -E 'CACHED_RECENT|CACHED_ACTIVITY|CACHED_EMPTY|TOP_APP|FOREGROUND|BACKGROUND|JoinCgroup|Controller|Path|freezer' "$CONFIG" 2>/dev/null | head -n 12 | tr '\n' ';')"
    [ -n "$PROFILE_HINTS" ] && emit_detail "CONFIG_HINTS_$CONFIG_COUNT" "$PROFILE_HINTS"
done < "$FILES"
emit "CONFIG_FILE_COUNT" "$CONFIG_COUNT"

INIT_FILES="$WORK/init-files.txt"
: > "$INIT_FILES"
for ROOT in / /system/etc/init /system_root/system/etc/init /vendor/etc/init /product/etc/init /system_ext/etc/init /odm/etc/init; do
    [ -d "$ROOT" ] || continue
    if [ "$ROOT" = "/" ]; then
        for INIT_FILE in /init.rc /init.*.rc; do
            [ -f "$INIT_FILE" ] && printf '%s\n' "$INIT_FILE" >> "$INIT_FILES"
        done
    else
        find "$ROOT" -type f -name '*.rc' -print 2>/dev/null >> "$INIT_FILES"
    fi
done
sort -u "$INIT_FILES" -o "$INIT_FILES" 2>/dev/null
INIT_COUNT=0
while IFS= read -r INIT_FILE; do
    [ -f "$INIT_FILE" ] || continue
    INIT_COUNT=$((INIT_COUNT + 1))
    emit_detail "INIT_FILE_$INIT_COUNT" "$INIT_FILE"
    INIT_HINTS="$(grep -E 'task_profiles|oom_score_adj|cgroup|freezer|freeze|cached' "$INIT_FILE" 2>/dev/null | head -n 8 | tr '\n' ';')"
    [ -n "$INIT_HINTS" ] && emit_detail "INIT_HINTS_$INIT_COUNT" "$INIT_HINTS"
done < "$INIT_FILES"
emit "INIT_FILE_COUNT" "$INIT_COUNT"

emit "KSU_DAEMON_PRESENT" "$([ -x /data/adb/ksud ] && echo 1 || echo 0)"
emit "MAGISK_DIRECTORY_PRESENT" "$([ -d /data/adb/magisk ] && echo 1 || echo 0)"
emit "MAGISK_MODULES_DIRECTORY_PRESENT" "$([ -d /data/adb/modules ] && echo 1 || echo 0)"
emit "KSU_DIRECTORY_PRESENT" "$([ -d /data/adb/ksu ] && echo 1 || echo 0)"
emit "APATCH_DIRECTORY_PRESENT" "$([ -d /data/adb/ap ] && echo 1 || echo 0)"

SELINUX="unknown"
if command -v getenforce >/dev/null 2>&1; then
    SELINUX="$(getenforce 2>/dev/null)"
elif [ -r /sys/fs/selinux/enforce ]; then
    [ "$(cat /sys/fs/selinux/enforce 2>/dev/null)" = "1" ] && SELINUX="Enforcing" || SELINUX="Permissive"
fi
emit "INSTALL_ENV_SELINUX_MODE" "$SELINUX"

for MOUNTPOINT in /system /system_root /vendor /product /system_ext /odm /apex /data; do
    if grep -q "[[:space:]]$MOUNTPOINT[[:space:]]" /proc/mounts 2>/dev/null; then
        emit "MOUNT_$MOUNTPOINT" "mounted"
    else
        emit "MOUNT_$MOUNTPOINT" "not-mounted"
    fi
done

emit "PATCHER_MODE" "inventory-only"
ui_print "VAMR: capability inventory saved to $REPORT"
ui_print "VAMR: no Android configuration was modified."
exit 0
