#!/sbin/sh
# VAMR installer entry point. Mutating stages are intentionally gated until
# the Android/OEM adapters and transactional restore logic are validated.

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd)"
[ -n "$SCRIPT_DIR" ] || exit 0

case "${1:-preflight}" in
    preflight|inventory)
        exec sh "$SCRIPT_DIR/capability_scan.sh"
        ;;
    *)
        echo "VAMR: unsupported installer stage: $1" >&2
        exit 2
        ;;
esac
