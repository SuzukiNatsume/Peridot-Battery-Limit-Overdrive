#!/system/bin/sh
# Run only inside the staging namespace. Never write to stock.
set -eu
stock=$1
payload=$2
dest=$3
case "$dest" in /dev/peridot-adsp.??????/image) ;; *) exit 1 ;; esac
[ -d "$dest" ] && [ ! -L "$dest" ] && [ "$dest" != "$stock" ] || exit 1
meta() { stat -c '%u:%g:%a' "$1"; }
fail() { echo "STAGE ERROR: $1"; exit 1; }
[ "$(meta "$dest")" = "$(meta "$stock")" ] || fail 'directory metadata'
# Reuse only the copied inode for the slot present exclusively in the new set.
[ ! -e "$dest/adsp.b25" ] && [ ! -L "$dest/adsp.b25" ] || fail 'unexpected b25'
mv "$dest/adsp.b24" "$dest/adsp.b25" || fail 'missing b24'
for file in "$payload"/adsp*; do
    name=${file##*/}
    original=$stock/$name
    [ "$name" != adsp.b25 ] || original=$stock/adsp.b24
    out=$dest/$name
    for path in "$file" "$original" "$out"; do
        [ -f "$path" ] && [ ! -L "$path" ] || fail "$name type"
    done
    # Truncate the private copy in place so the original owner and mode survive.
    cat "$file" > "$out" || fail "$name copy"
    expected=$(meta "$original") || fail "$name stat"
    [ "$(meta "$out")" = "$expected" ] || fail "$name metadata"
done
echo "STAGE: stock uid/gid/mode verified, b49=$(meta "$dest/adsp.b49")"
