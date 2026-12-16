#!/system/bin/sh
MODDIR=${0%/*}
target=/vendor/firmware_mnt/image
payload="$MODDIR/adsp-files"
status="$MODDIR/last-boot.txt"
umask 077
: > "$status" || exit 1

note() { printf '%s\n' "$*" >> "$status"; }
stop() { note "SKIPPED: $*"; exit 0; }
ns() { /system/bin/nsenter -t 1 -m -- "$@"; }

[ "$(getprop ro.product.device)" = peridot ] || stop 'Device is not peridot.'
case "$(getprop ro.build.fingerprint)" in
  Redmi/peridot/peridot:17/*/OS4.0.3.0.XNPCNXM:user/release-keys) ;;
  *) stop 'Unexpected base firmware.' ;;
esac
[ -x /system/bin/nsenter ] || stop 'nsenter is unavailable.'
is_ueventd_parent() {
    case "$1" in ''|*[!0-9]*) return 1 ;; esac
    [ "$(cat "/proc/$1/comm" 2>/dev/null)" = ueventd ] &&
        grep -Eq '^PPid:[[:space:]]+1$' "/proc/$1/status" 2>/dev/null
}
ueventd_pid=$(getprop init.svc_debug_pid.ueventd)
if ! is_ueventd_parent "$ueventd_pid"; then
    ueventd_pid=''
    for candidate in /proc/[0-9]*; do
        candidate=${candidate##*/}
        is_ueventd_parent "$candidate" || continue
        [ -z "$ueventd_pid" ] || stop 'Multiple init-owned ueventd processes.'
        ueventd_pid=$candidate
    done
fi
[ -n "$ueventd_pid" ] || stop 'Could not find the init-owned ueventd process.'
read -r uptime unused </proc/uptime
note "CHECK: ueventd pid=$ueventd_pid uptime=$uptime"
init_ns=$(readlink /proc/1/ns/mnt) || stop 'Cannot inspect init mount namespace.'
loader_ns=$(readlink "/proc/$ueventd_pid/ns/mnt") || stop 'Cannot inspect ueventd mount namespace.'
[ "$init_ns" = "$loader_ns" ] || stop 'ueventd and init use different mount namespaces.'

remote=''
for path in /sys/class/remoteproc/remoteproc*; do
    [ -r "$path/name" ] || continue
    case "$(cat "$path/name")" in
        *adsp*) [ -z "$remote" ] || stop 'Multiple ADSP remote processors.'; remote="$path" ;;
    esac
done
[ -n "$remote" ] || stop 'ADSP state is not available.'
note "REMOTE: ${remote##*/}"
note "BOOT: $(cat /proc/sys/kernel/random/boot_id 2>/dev/null)"

check_early() {
    [ "$(cat "$remote/state" 2>/dev/null)" = offline ] || return 1
    bootlog=$(/system/bin/dmesg 2>/dev/null) || return 1
    [ -n "$bootlog" ] || return 1
    if printf '%s\n' "$bootlog" | grep -Eiq 'powering up .*remoteproc-adsp|remoteproc-adsp.*(loading .*adsp|firmware load|is now up)|ueventd:.*loading .*adsp(_dtb)?\.(mdt|b[0-9][0-9])'; then
        return 1
    fi
}
check_early || stop 'ADSP load already started, or its timing cannot be verified.'

check_manifest() {
    ns /system/bin/sh -c 'cd "$1" && /system/bin/sha256sum -c "$2"' sh "$1" "$2" >> "$status" 2>&1
}
check_manifest "$target" "$MODDIR/stock.sha256" || stop 'Stock ADSP fingerprint does not match.'
check_manifest "$payload" "$MODDIR/replacement.sha256" || stop 'Replacement files failed verification.'

stage=$(ns /system/bin/mktemp -d /dev/peridot-adsp.XXXXXX) || stop 'Could not make staging directory.'
release_stage() {
    ns /system/bin/umount "$stage" >> "$status" 2>&1 || true
    ns /system/bin/rmdir "$stage" >> "$status" 2>&1 || true
}
trap release_stage EXIT
ns /system/bin/mount -t tmpfs -o 'size=256m,context=u:object_r:firmware_file:s0' tmpfs "$stage" >> "$status" 2>&1 ||
    stop 'Could not mount firmware staging tmpfs.'
ns /system/bin/cp -a "$target" "$stage/" >> "$status" 2>&1 || stop 'Could not copy complete stock firmware directory.'
ns /system/bin/sh "$MODDIR/stage-adsp.sh" "$target" "$payload" "$stage/image" >> "$status" 2>&1 ||
    stop 'Could not preserve firmware metadata. No bind was attempted.'
check_manifest "$stage/image" "$MODDIR/replacement.sha256" || stop 'Staged firmware failed verification.'
ns /system/bin/mount -o remount,ro "$stage" >> "$status" 2>&1 || stop 'Could not make firmware staging read-only.'
check_early || stop 'ADSP load began before the staged firmware was ready.'
ns /system/bin/mount --bind "$stage/image" "$target" >> "$status" 2>&1 || stop 'Firmware bind mount failed.'
# Verify that init and ueventd will see the replacement header at the original path.
if [ "$(ns /system/bin/sha256sum "$target/adsp.mdt" 2>/dev/null | cut -d ' ' -f 1)" != "$(grep '  adsp.mdt$' "$MODDIR/replacement.sha256" | cut -d ' ' -f 1)" ]; then
    if ns /system/bin/umount "$target" >> "$status" 2>&1; then
        stop 'Overlay verification failed and the overlay was unmounted.'
    fi
    note 'ERROR: Overlay verification and unmount failed. Disable this module and reboot.'
    exit 1
fi
note 'MOUNTED: Replacement header verified. Check runtime state separately.'
