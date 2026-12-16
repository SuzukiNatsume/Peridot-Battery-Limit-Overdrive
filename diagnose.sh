#!/system/bin/sh
# Accept dmesg on stdin. Keep direct loader failures separate from lifecycle events.
events=$(grep -Ei 'remoteproc-adsp|avc:.*denied.*adsp(_dtb)?\.(b[0-9]+|mdt)|ueventd.*adsp(_dtb)?\.(b[0-9]+|mdt)')
if [ -z "$events" ]; then
    echo 'No ADSP log available. Boot and direct read results unknown.'
    exit 0
fi
count() { printf '%s\n' "$events" | grep -Eic "$1"; }
denied=$(count 'remoteproc-adsp.*loading .*failed with error -13([^0-9]|$)')
missing=$(count 'remoteproc-adsp.*Direct firmware load .*failed with error -2([^0-9]|$)')
avc=$(count 'avc:.*denied')
echo "Direct path EACCES (-13): $denied attempts. Direct ENOENT (-2): $missing reports."
echo "Matching AVC denials: $avc. Zero does not rule out policy restrictions."
printf '%s\n' "$events" | awk '
/avc:.*denied/ {
    if (/relabelfrom/) relabel++
    else other++
}
/remoteproc-adsp.*Direct firmware load for .*failed with error -2$/ {
    name=$0
    sub(/^.*Direct firmware load for /,"",name)
    sub(/ failed with error -2$/,"",name)
    pending[name]++
    total++
}
/ueventd: found .*remoteproc-adsp/ {
    name=$0
    sub(/^.*ueventd: found /,"",name)
    sub(/ for .*/,"",name)
    if (name=="/vendor/firmware_mnt/image/adsp.b25") replacement=1
    if (name=="/vendor/firmware_mnt/image/adsp.b24") stock=1
    sub(/^.*\//,"",name)
    if (pending[name]>0) { pending[name]--; resolved++ }
}
END {
    printf "AVC relabelfrom: %d, other matching AVC: %d\n",relabel,other
    if (total) {
        printf "ueventd subsequently found %d/%d direct misses.\n",resolved,total
        for (file in pending) if (pending[file]>0) print "No later find in log:",file
    } else print "No direct misses in available log."
    if (replacement && stock) print "Both b24 and b25 observed. Check boot history."
    else if (replacement) print "ueventd found replacement-only adsp.b25."
    else if (stock) print "ueventd found stock-only adsp.b24."
}'
last=$(printf '%s\n' "$events" | grep -Ei 'remoteproc-adsp.*(is now up|crash|fatal|stopped|failed to boot|powering up)|powering up .*remoteproc-adsp' | tail -n 1)
case "$last" in
    *'is now up'*) echo 'ADSP startup observed. Charging behavior unverified.' ;;
    '') echo 'No final ADSP startup event in available log.' ;;
    *) echo 'Check latest lifecycle event and live state.' ;;
esac
echo 'Recent loader messages (up to 6):'
printf '%s\n' "$events" | grep -Ei 'failed|denied|crash|fatal|ueventd' | tail -n 6
[ -z "$last" ] || printf '%s\n' "$last"
