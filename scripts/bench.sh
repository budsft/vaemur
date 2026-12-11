#!/usr/bin/env bash
# Compares Vaemur with KClock on this machine: memory (PSS) and CPU with
# three running timers, window visible and window hidden. Both apps run
# against throwaway config dirs and on a private D-Bus session, so your
# real timers, and a Vaemur or KClock you have open, are never touched.
#
#   scripts/bench.sh [path/to/vaemur]      (default: target/release/vaemur)
#   SECS=60 scripts/bench.sh               (sampling window, default 30 s)
#
# Needs: kclock + kclockd, dbus-run-session and gdbus.
set -euo pipefail

# Run on a bus of our own, so both apps start fresh beside the real ones.
if [[ -z ${VAEMUR_BENCH_BUS:-} ]]; then
    VAEMUR_BENCH_BUS=1 exec dbus-run-session -- "$0" "$@"
fi

BIN=$(realpath "${1:-target/release/vaemur}")
SECS=${SECS:-30}
SETTLE=${SETTLE:-6}
HZ=$(getconf CLK_TCK)
TMP=$(mktemp -d)
PIDS=()

cleanup() {
    for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null || true; done
    # Services the apps woke on our private bus (portals, secret service)
    # would outlive it: stop everything of ours attached to it.
    local bus=${DBUS_SESSION_BUS_ADDRESS:-} q
    if [[ -n $bus ]]; then
        for q in $(pgrep -u "$(id -u)"); do
            [[ $q == "$$" ]] && continue
            tr '\0' '\n' < "/proc/$q/environ" 2>/dev/null | grep -qxF "DBUS_SESSION_BUS_ADDRESS=$bus" \
                && kill "$q" 2>/dev/null || true
        done
    fi
    wait 2>/dev/null || true
    rm -rf "$TMP"
}
trap cleanup EXIT

[[ -x $BIN ]] || { echo "No binary at $BIN (cargo build --release)" >&2; exit 1; }

# -- helpers -----------------------------------------------------------------
pss_kb() {   # total PSS of the given pids, in kB
    local total=0 p v
    for p in "$@"; do
        v=$(awk '/^Pss:/ {print $2}' "/proc/$p/smaps_rollup" 2>/dev/null || echo 0)
        total=$((total + v))
    done
    echo "$total"
}
ticks() {    # utime+stime of the given pids
    local total=0 p
    for p in "$@"; do
        total=$((total + $(awk '{print $14 + $15}' "/proc/$p/stat" 2>/dev/null || echo 0)))
    done
    echo "$total"
}
switches() { # context switches of every thread: a proxy for wakeups
    local total=0 p f
    for p in "$@"; do
        for f in /proc/"$p"/task/*/status; do
            total=$((total + $(awk '/ctxt_switches/ {s += $2} END {print s+0}' "$f" 2>/dev/null || echo 0)))
        done
    done
    echo "$total"
}
measure() {  # label pid...
    local label=$1; shift
    sleep "$SETTLE"
    local t0 s0 t1 s1
    t0=$(ticks "$@"); s0=$(switches "$@")
    sleep "$SECS"
    t1=$(ticks "$@"); s1=$(switches "$@")
    local pss cpu wake
    pss=$(pss_kb "$@")
    cpu=$(awk -v d=$((t1 - t0)) -v hz="$HZ" -v s="$SECS" 'BEGIN {printf "%.2f", d / hz / s * 100}')
    wake=$(awk -v d=$((s1 - s0)) -v s="$SECS" 'BEGIN {printf "%.1f", d / s}')
    printf "%-34s %9.1f MiB %8s %% %10s /s\n" "$label" "$(awk -v k="$pss" 'BEGIN {print k / 1024}')" "$cpu" "$wake"
}
# D-Bus calls go to $DBUS_SESSION_BUS_ADDRESS: the private bus.
wait_for_bus_name() {
    for _ in $(seq 1 50); do
        gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
            --method org.freedesktop.DBus.NameHasOwner "$1" 2>/dev/null | grep -q true && return 0
        sleep 0.1
    done
    return 1
}

# -- Vaemur -----------------------------------------------------------------
VCFG=$TMP/vaemur
mkdir -p "$VCFG/vaemur"
end=$(( $(date +%s%3N) + 2 * 3600 * 1000 ))
cat > "$VCFG/vaemur/state.json" <<EOF
{"version":1,"next_id":10,"current_group":0,
 "settings":{"animation":"none","view":"regular","sizes":{}},
 "groups":[{"id":1,"name":"General","icon":"general","accent":"#8b5cf6","timers":[
  {"id":2,"label":"One","duration_ms":7200000,"state":"running","end_ms":$end},
  {"id":3,"label":"Two","duration_ms":7200000,"state":"running","end_ms":$((end + 333))},
  {"id":4,"label":"Three","duration_ms":7200000,"state":"running","end_ms":$((end + 666))}]}]}
EOF

printf "%-34s %13s %10s %13s\n" "scenario (3 running timers)" "PSS" "CPU" "ctx switches"

XDG_CONFIG_HOME=$VCFG "$BIN" >/dev/null 2>&1 &
vp=$!; PIDS+=("$vp")
measure "Vaemur, window visible" "$vp"
kill "$vp"; wait "$vp" 2>/dev/null || true

XDG_CONFIG_HOME=$VCFG "$BIN" --hidden >/dev/null 2>&1 &
vp=$!; PIDS+=("$vp")
measure "Vaemur, window hidden" "$vp"
kill "$vp"; wait "$vp" 2>/dev/null || true

# -- KClock -----------------------------------------------------------------
KCFG=$TMP/kclock
mkdir -p "$KCFG/config" "$KCFG/data"
export XDG_CONFIG_HOME=$KCFG/config XDG_DATA_HOME=$KCFG/data
kclockd >/dev/null 2>&1 &
kd=$!; PIDS+=("$kd")
wait_for_bus_name org.kde.kclockd || { echo "kclockd did not start" >&2; exit 1; }
for name in One Two Three; do
    gdbus call --session --dest org.kde.kclockd --object-path /Timers \
        --method org.kde.kclock.TimerModel.addTimer 7200 "$name" false "" true >/dev/null 2>&1 \
        || gdbus call --session --dest org.kde.kclockd --object-path /Timers \
            --method local.kclockd.TimerModel.addTimer 7200 "$name" false "" true >/dev/null
done

kclock --page Timers >/dev/null 2>&1 &
kp=$!; PIDS+=("$kp")
measure "KClock + kclockd, window visible" "$kp" "$kd"
kill "$kp"; wait "$kp" 2>/dev/null || true

measure "KClock (kclockd only), hidden" "$kd"
