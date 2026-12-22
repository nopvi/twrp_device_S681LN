#!/sbin/sh
# start_storage_proxies.sh - start the TEE ss proxies after /data and prodnv
# are mounted and the DE key has made /data/vendor/sprd_ss accessible.

LOG=/tmp/start_storage_proxies.log
exec > "$LOG" 2>&1

# init mount rejects noatime on ext4, mount prodnv here instead
i=0
while [ $i -lt 30 ] && ! grep -q ' /mnt/vendor ' /proc/mounts; do
    mkdir -p /mnt/vendor
    mount -t ext4 /dev/block/by-name/prodnv /mnt/vendor 2>/dev/null
    sleep 1
    i=$((i + 1))
done

if ! grep -q ' /mnt/vendor ' /proc/mounts; then
    echo "prodnv mount failed after ${i}s"
fi

# TWRP mounts /data (metadata-decrypted) during startup.
i=0
while [ $i -lt 120 ]; do
    grep -q ' /data ' /proc/mounts && break
    sleep 1
    i=$((i + 1))
done

if ! grep -q ' /data ' /proc/mounts; then
    echo "/data not mounted after ${i}s, aborting"
    exit 1
fi
echo "/data mounted after ${i}s"

# /data/vendor/sprd_ss lives behind the DE key; TWRP installs that key a
# little after mounting /data. Retry until the directory is really writable.
i=0
while [ $i -lt 60 ]; do
    if mkdir -p /data/vendor/sprd_ss /mnt/vendor/productinfo/sprd_ss /mnt/vendor/sprd_ss 2>/dev/null \
        && chown system:system /data/vendor/sprd_ss /mnt/vendor/productinfo/sprd_ss /mnt/vendor/sprd_ss 2>/dev/null \
        && chmod 0770 /data/vendor/sprd_ss /mnt/vendor/productinfo/sprd_ss /mnt/vendor/sprd_ss 2>/dev/null \
        && touch /data/vendor/sprd_ss/.twrp_probe 2>/dev/null; then
        rm -f /data/vendor/sprd_ss/.twrp_probe 2>/dev/null
        echo "storage dirs ready after ${i}s"
        break
    fi
    sleep 1
    i=$((i + 1))
done

if [ $i -ge 60 ]; then
    echo "/data/vendor/sprd_ss not usable after ${i}s, aborting"
    exit 1
fi

# stock order: rpmb first, a ns-first connect wedges the ss server.
# rpmb needs /mnt/vendor/productinfo/vrpmbkey.txt which recovery does not
# provision, so it is best effort; ns and prod carry gatekeeper storage.
setprop ctl.start vendor.rpmbproxy
sleep 1

setprop ctl.start vendor.nsproxy
i=0
while [ $i -lt 20 ] && [ "$(getprop init.svc.vendor.nsproxy)" != "running" ]; do
    sleep 1
    i=$((i + 1))
done
if [ "$(getprop init.svc.vendor.nsproxy)" != "running" ]; then
    echo "vendor.nsproxy failed to start"
    exit 1
fi

setprop ctl.start vendor.prodproxy
i=0
while [ $i -lt 20 ] && [ "$(getprop init.svc.vendor.prodproxy)" != "running" ]; do
    sleep 1
    i=$((i + 1))
done
if [ "$(getprop init.svc.vendor.prodproxy)" != "running" ]; then
    echo "vendor.prodproxy failed to start"
    exit 1
fi

echo "storage proxies started"
setprop twrp.storage.ready 1
