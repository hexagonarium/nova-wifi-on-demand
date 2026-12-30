#!/system/bin/sh
cd /data/adb/modules/nova_scan_demand || exit 1
# Wait only during boot, outside the boot-blocking stage.
i=0
while [ "$(getprop sys.boot_completed)" != 1 ]; do
  [ ! -e disable ] && [ ! -e remove ] || exit 0
  i=$((i+1))
  [ "$i" -lt 180 ] || exit 1
  sleep 1
done
[ ! -e disable ] && [ ! -e remove ] || exit 0
rm -f stop
nohup setsid /system/bin/sh "$PWD/watch.sh" </dev/null >>session.log 2>&1 &
