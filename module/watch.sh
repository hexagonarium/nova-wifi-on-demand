#!/system/bin/sh
cd "${0%/*}" || exit 1
exec 9>lock
flock -n 1 >&9 || exit 1
echo $$ >running
say(){ echo "$(date +%T) $*"; }
state=unknown
setscan(){
  [ "$state" = "$1" ] && return
  if [ "$1" = enabled ]; then
    timeout 6 cmd wifi enable-scanning enabled -h
  else
    timeout 6 cmd wifi enable-scanning disabled
  fi
  if [ $? = 0 ]; then state=$1; say "$1 ($2)"; else say "control failed"; return 1; fi
}
cleanup(){
  trap - EXIT INT TERM HUP
  for pid in $reader $network $control; do kill "$pid" 2>/dev/null; done
  if [ "$state" != enabled ]; then
    timeout 6 cmd wifi enable-scanning enabled -h && say "restored scanning" || say "restore failed, reboot"
  fi
  rm -f running stop events
  say stopped
}
trap cleanup EXIT
trap 'exit 0' INT TERM HUP
rm -f events
mkfifo events || exit 1
exec 7<>events
logcat -b events -T 1 -v raw wm_set_resumed_activity:I screen_toggled:I '*:S' >events 7>&- 9>&- &
reader=$!
ip -o monitor link >events 7>&- 9>&- &
network=$!
/data/adb/magisk/busybox inotifyd - .:nmD >events 7>&- 9>&- &
control=$!
say "event mode started"
last=unknown
evt=start
while :; do
  [ ! -e stop ] && [ ! -e disable ] && [ ! -e remove ] && [ -f watch.sh ] || break
  case "$evt" in
    *wlan0:*|start|*Activity*|*Settings*|\[*|0|1|2) ;;
    *) read -r evt <&7 || break; continue;;
  esac
  # Only settle a burst of real events. No periodic wakeups.
  sleep 0.6
  while read -r -t 0.05 extra <&7; do :; done
  [ ! -e stop ] && [ ! -e disable ] && [ ! -e remove ] || break
  for pid in $reader $network $control; do kill -0 "$pid" 2>/dev/null || { say "listener stopped"; exit 1; }; done
  link=down
  if read -r carrier 2>/dev/null </sys/class/net/wlan0/carrier && [ "$carrier" = 1 ]; then link=up; fi
  if [ "$link" != "$last" ]; then state=unknown; last=$link; fi
  if [ "$link" = down ]; then
    if timeout 4 cmd wifi status |grep -q '^Wifi is enabled'; then setscan enabled disconnected || exit 1
    else state=unknown; fi
  else
    win=$(timeout 3 dumpsys window displays | grep 'mCurrentFocus=' | head -1)
    [ -n "$win" ] || { say 'no window state'; exit 1; }
    case "$win" in
      *com.android.settings/*Wifi*|*com.android.settings/*WiFi*|*com.android.settings/*Internet*|*InternetDialog*)
        if [ "$state" != enabled ]; then
          setscan enabled settings || exit 1
          sleep 1
          timeout 5 cmd wifi start-scan
        fi;;
      *) setscan disabled connected || exit 1;;
    esac
  fi
  read -r evt <&7 || break
done
