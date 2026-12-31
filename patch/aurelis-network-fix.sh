#!/system/bin/sh
# Aurelis Nocturn network compatibility fix.
# Keep CUBIC and pfifo_fast selected for ROMs that override net defaults.

case "$(uname -r)" in
    *Aurelis-Nocturn*) ;;
    *) while true; do sleep 3600; done ;;
esac

TC=/system/bin/tc
CC=/proc/sys/net/ipv4/tcp_congestion_control
DEFAULT_QDISC=/proc/sys/net/core/default_qdisc

until [ "$(getprop sys.boot_completed)" = "1" ]; do
    sleep 5
done

while true; do
    if [ -w "$CC" ]; then
        current_cc="$(cat "$CC" 2>/dev/null)"
        [ "$current_cc" = "cubic" ] || printf '%s\n' cubic > "$CC" 2>/dev/null
    fi

    if [ -w "$DEFAULT_QDISC" ]; then
        current_qdisc="$(cat "$DEFAULT_QDISC" 2>/dev/null)"
        [ "$current_qdisc" = "pfifo_fast" ] ||
            printf '%s\n' pfifo_fast > "$DEFAULT_QDISC" 2>/dev/null
    fi

    if [ -x "$TC" ] && [ -d /sys/class/net/wlan0 ]; then
        if ! "$TC" qdisc show dev wlan0 2>/dev/null |
            grep -q 'qdisc pfifo_fast .*root'; then
            "$TC" qdisc replace dev wlan0 root pfifo_fast 2>/dev/null
        fi
    fi

    sleep 30
done
