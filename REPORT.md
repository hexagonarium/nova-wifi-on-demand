# Retroid Pocket Nova Wi-Fi scanner can saturate one CPU core

On one Retroid Pocket Nova, Android’s `WifiScanningService` consumed **99.7% of one CPU core for 59 seconds** while Wi-Fi remained connected. The thread was still running when measurement ended. This can explain sustained CPU use while the handheld appears idle.

Tested on Android 13, firmware `RPN_V1.0.0.436_20260722_083524_user`, Wi-Fi module `330400000` and Magisk 30.7. The number of affected devices and firmware versions is unknown.

## What happened

| Observation | Scanner CPU, as a percentage of one core |
| --- | ---: |
| First 30 seconds measured after reboot with Wi-Fi off | 0% |
| Connected after a clean reboot, six 5-second samples | 0.000–0.029% |
| Stuck during scan testing, three consecutive 4-second samples | 99.93%, 99.53%, 99.78% |
| Later recurrence without a manual scan, 59.2 seconds | 99.7% |

In one test, three scans returned 14 fresh results each. The fourth produced no fresh results and the scanner stayed busy. Four scans is an observation from that run, not a known threshold. Turning Wi-Fi off after the thread got stuck did not clear it. Rebooting restored normal operation temporarily.

The Android setting that allows scanning while Wi-Fi is off was already disabled. Android can still [scan while connected](https://source.android.com/docs/core/connect/wifi-network-selection).

## Where the CPU time went

Repeated Java thread dumps from `system_server` showed the same call path during the high-CPU periods. The top frame was identical before and after a reboot and recurrence.

```text
WifiScanningService (Runnable)
  InformationElementUtil$MultiLink.parseLinkInfoField (InformationElementUtil.java:975)
  InformationElementUtil$MultiLink.from               (InformationElementUtil.java:1096)
  NetworkDetail.<init>                                (NetworkDetail.java:261)
  WifiNative.convertNativeScanResults                  (WifiNative.java:1837)
  WifiNative.getScanResults                            (WifiNative.java:1750)
```

This points to Android parsing Wi-Fi Multi-Link information in scan results. A device can see this information from surrounding networks without connecting to them. We could not isolate the triggering access point or frame. The trace alone cannot establish the exact parser defect.

## How to check another Nova

With ADB connected, run `adb shell`, then use these read-only commands in a root shell. The thread ID can change after reboot.

```sh
su
pid=$(pidof system_server)
tid=$(ps -A -T | awk -v p="$pid" '$2 == p && /WifiScanningSer/ {print $3; exit}')
echo "system_server=$pid scanner=$tid"
```

If both IDs are present, run the following in the same shell while the device is idle.

```sh
for i in 1 2; do
  cat /proc/uptime
  cat /proc/$pid/task/$tid/schedstat
  sleep 5
done
```

Use the first number on each line. Divide the increase in scanner runtime (nanoseconds) by the increase in uptime (seconds) times one billion, then multiply by 100. For example, 59.05 seconds of CPU time over 59.2 elapsed seconds is 99.7% of **one core**. The thread can move between cores. A brief spike during a scan is normal. Check several intervals before drawing conclusions.

## What the workaround changes

The [Magisk module](README.md) pauses framework scans after connecting and restores discovery when Wi-Fi settings open or the connection drops. It cannot reliably stop a parser that is already stuck. Reboot first if the problem is active.

After a full reboot, the watcher started automatically. Wi-Fi reconnected after three off/on cycles and all five HTTPS checks passed. The scanner used 0% in steady-state samples. The watcher and its helpers averaged 0.00965% of one core during the final 15 seconds.

These are short tests on one device. Manual scans can still trigger the issue. Limiting scans can affect roaming and nearby network discovery. A durable fix would require correcting the parser. If reporting another occurrence, include the firmware build, sample duration and relevant stack frames. Remove network names and addresses before posting.
