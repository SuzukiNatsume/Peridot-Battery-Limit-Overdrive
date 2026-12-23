device=$(getprop ro.product.device)
[ "$device" = peridot ] || abort "Unsupported device: ${device:-unknown}. This module only supports peridot."
ui_print "Device check passed: peridot"

# Apply the platform's default labels only to the private data payload.
case "$MODPATH" in
    /data/adb/modules_update/peridot_adsp_305_overlay|/data/adb/modules/peridot_adsp_305_overlay) ;;
    *) abort "Unexpected install directory" ;;
esac
[ -d "$MODPATH/adsp-files" ] && [ ! -L "$MODPATH/adsp-files" ] || abort "Invalid payload directory"
/system/bin/restorecon -R "$MODPATH/adsp-files" || abort "Could not restore payload labels"
