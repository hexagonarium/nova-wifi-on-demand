#!/system/bin/sh
cd /data/adb/modules/nova_scan_demand || exit 1
if [ -e disable ] || [ -e remove ]; then echo "Module disabled"; exit 1; fi
if [ -s running ] && tr '\000' '\n' 2>/dev/null <"/proc/$(cat running)/cmdline" | grep -qxF "$PWD/watch.sh"; then
  touch stop
  echo "Stopping and restoring Android scanning..."
else
  rm -f stop
  nohup setsid /system/bin/sh "$PWD/watch.sh" </dev/null >>session.log 2>&1 &
  echo "Starting for this boot only..."
fi
sleep 6
tail -4 session.log
