# Nova Wi-Fi On Demand

A Magisk workaround for the Retroid Pocket Nova. On my device, Android’s Wi-Fi scanner occasionally consumed **almost 100% of one CPU core** even while idle. [Read the measurements and stack trace findings](REPORT.md).

## What changes

The module pauses Android Wi-Fi scanning while connected. Opening Wi-Fi settings or losing the connection enables discovery again. The watcher responds to Android activity, screen and network events. It uses no polling timer after startup.

**Limitations** — Manual scans can still trigger the loop. Nearby network lists, roaming and apps that rely on scans may be affected. If the scanner is already stuck, reboot. The module does not patch Android’s parser.

## Install

Tested on one rooted Nova running Android 13 and Magisk 30.7. The service passed a reboot and three reconnect cycles. The packaged ZIP still needs a clean installation test.

1. Download [nova-wifi-on-demand-v0.3.zip](https://github.com/hexagonarium/nova-wifi-on-demand/raw/refs/heads/main/nova-wifi-on-demand-v0.3.zip), or build it below. GitHub’s source archive has a different layout.
2. In Magisk, open **Modules → Install from storage** and select the module ZIP.
3. Reboot. Open Wi-Fi settings to check discovery, then leave settings and check that internet access still works.

## Controls

- **Action** pauses or restarts the watcher for this boot.
- **Disable** stops the watcher and prevents startup. Reboot to restore Android’s default scanning policy.
- **Remove** uninstalls the module on reboot.

The watcher reads local activity events and network link changes. It records state transitions in `/data/adb/modules/nova_scan_demand/session.log`. No telemetry is sent.

## Build from source

From the repository root in PowerShell, run

```powershell
Compress-Archive -Path ./module/* -DestinationPath ./nova-wifi-on-demand-v0.3.zip
```

Published ZIP SHA-256

    196632a164b7eb525b1ff12790c2a6495661094db829a7605ebf65066c439009
