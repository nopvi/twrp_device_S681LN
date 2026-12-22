#!/system/bin/sh
# UFS LUNs 1 and 2 hold the two SPL slots on this platform. The kernel names
# them sdb/sdc and does not create by-name links for them, so create the
# by-name/spl_a and by-name/spl_b links from the sysfs topology for TWRP's
# slotselect handling.

spl_a_attr="0:0:0:1/block"
spl_b_attr="0:0:0:2/block"

retries=0
while [ $retries -lt 10 ]; do
    if [ -d /dev/block/by-name ] && [ -e /sys/class/block/sdb ] && [ -e /sys/class/block/sdc ]; then
        break
    fi
    sleep 1
    retries=$((retries + 1))
done

[ -d /dev/block/by-name ] || exit 1

for dev in sda sdb sdc; do
    [ -e "/sys/class/block/$dev" ] || continue
    path=$(find /sys/devices/platform/soc -name "$dev" 2>/dev/null | head -n 1)
    [ -n "$path" ] || continue
    case "$path" in
        *"$spl_a_attr"*)
            [ -e /dev/block/by-name/spl_a ] || ln -s "/dev/block/$dev" /dev/block/by-name/spl_a
            ;;
    esac
    case "$path" in
        *"$spl_b_attr"*)
            [ -e /dev/block/by-name/spl_b ] || ln -s "/dev/block/$dev" /dev/block/by-name/spl_b
            ;;
    esac
done

exit 0
