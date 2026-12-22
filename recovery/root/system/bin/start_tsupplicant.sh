#!/sbin/sh
# start_tsupplicant.sh - mount /odm if TWRP unmounted it, start the TEE TA
# supplier and wait for the gatekeeper TA to load before signalling ready.

LOG=/tmp/start_tsupplicant.log
exec > "$LOG" 2>&1

TA=/odm/firmware/gatekeeper.elf

i=0
while [ $i -lt 60 ] && [ "$(getprop twrp.storage.ready)" != "1" ]; do
    sleep 1
    i=$((i + 1))
done
echo "storage ready after ${i}s"

if [ "$(getprop twrp.storage.ready)" != "1" ]; then
    echo "storage proxies not ready after ${i}s, aborting"
    exit 1
fi

# TWRP may have unmounted /odm after reading its props/fstab. There is no
# by-name/odm link on this platform, so mount the mapped logical partition.
slot="$(getprop ro.boot.slot_suffix)"
i=0
while [ $i -lt 30 ]; do
    [ -r "$TA" ] && break
    for dev in "/dev/block/mapper/odm${slot}" /dev/block/mapper/odm_a /dev/block/bootdevice/by-name/odm /dev/block/by-name/odm; do
        [ -e "$dev" ] || continue
        mount -t erofs -o ro "$dev" /odm 2>/dev/null && break
        mount -o ro "$dev" /odm 2>/dev/null && break
    done
    [ -r "$TA" ] && break
    sleep 1
    i=$((i + 1))
done

if [ ! -r "$TA" ]; then
    echo "$TA not readable after ${i} tries, aborting"
    exit 1
fi
echo "/odm mounted, TA readable after ${i}s"

setprop vendor.sprd.tsupplicant.enabled 1
i=0
while [ $i -lt 10 ] && [ "$(getprop init.svc.vendor.tsupplicant)" != "running" ]; do
    sleep 1
    i=$((i + 1))
done
if [ "$(getprop init.svc.vendor.tsupplicant)" != "running" ]; then
    echo "vendor.tsupplicant failed to start"
    exit 1
fi

# Give tamanager time to receive the gatekeeper ELF before the HAL starts.
sleep 2
setprop twrp.tsupplicant.ready 1
echo "tsupplicant ready"
