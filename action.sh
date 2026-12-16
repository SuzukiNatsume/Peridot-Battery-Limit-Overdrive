#!/system/bin/sh
case "$0" in */*) MODDIR=${0%/*} ;; *) MODDIR=. ;; esac
status=$MODDIR/last-boot.txt
remote=''
boot=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
if [ -r "$status" ] && [ -n "$boot" ] && grep -Fqx "BOOT: $boot" "$status"; then
    grep -E '^(STAGE|SKIPPED|MOUNTED|ERROR)' "$status"
    remote=$(sed -n 's/^REMOTE: \(remoteproc[0-9][0-9]*\)$/\1/p' "$status")
elif [ -r "$status" ] && ! grep -q '^BOOT:' "$status"; then
    grep '^SKIPPED:' "$status"
else
    echo 'No current boot record. Reboot after installation.'
fi
state=unknown
case "$remote" in
    remoteproc[0-9]*)
        path=/sys/class/remoteproc/$remote
        if grep -qi adsp "$path/name" 2>/dev/null; then
            state=$(cat "$path/state" 2>/dev/null) || state=unknown
        fi ;;
esac
echo "ADSP state: $state"
echo "Payload labels (adb_data_file): $(ls -Z "$MODDIR"/adsp-files/adsp* 2>/dev/null | grep -c 'u:object_r:adb_data_file:s0')/58"
/system/bin/dmesg 2>/dev/null | /system/bin/sh "$MODDIR/diagnose.sh"
