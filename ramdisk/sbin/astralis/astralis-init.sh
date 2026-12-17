#!/system/bin/sh
# Astralis Init.d Mods: one-shot, stage-based ramdisk script runner.
# Scripts are executed in lexical order as root by Android init.

STAGE="${1:-}"
ROOT="/sbin/astralis/init.d"
DIR="$ROOT/$STAGE"
LOG_TAG="AstralisInitD"

case "$STAGE" in
    post-fs-data|boot-completed) ;;
    *) /system/bin/log -t "$LOG_TAG" "Rejected invalid stage: $STAGE"; exit 2 ;;
esac

/system/bin/log -t "$LOG_TAG" "Starting stage: $STAGE"

[ -d "$DIR" ] || {
    /system/bin/log -t "$LOG_TAG" "Stage directory unavailable: $DIR"
    exit 0
}

# /dev is a boot-local tmpfs; mkdir provides an atomic once-per-boot guard.
LOCK="/dev/.astralis-initd-$STAGE"
if ! /system/bin/mkdir "$LOCK" 2>/dev/null; then
    /system/bin/log -t "$LOG_TAG" "Stage already executed: $STAGE"
    exit 0
fi

FAILED=0
for SCRIPT in "$DIR"/*.sh; do
    [ -f "$SCRIPT" ] || continue
    [ -x "$SCRIPT" ] || {
        /system/bin/log -t "$LOG_TAG" "Skipping non-executable script: $SCRIPT"
        continue
    }

    /system/bin/log -t "$LOG_TAG" "Running $SCRIPT"
    /system/bin/sh "$SCRIPT"
    STATUS=$?
    if [ "$STATUS" -ne 0 ]; then
        FAILED=1
        /system/bin/log -t "$LOG_TAG" "Script failed ($STATUS): $SCRIPT"
    else
        /system/bin/log -t "$LOG_TAG" "Completed $SCRIPT"
    fi
done

exit "$FAILED"
