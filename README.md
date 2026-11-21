# Fire TV vibehack tutorial

A no-root guide to replacing the Fire TV home screen with **Projectivy Launcher**,
redirecting the physical Home button with **Home on Fire**, stopping Amazon's
background tracking/telemetry, and containing OTA updates — while keeping Wi‑Fi,
the remote, Prime Video, Netflix, YouTube and other streaming apps working.

**Tested on:** Amazon Fire TV Stick 4K Max (2nd gen), model `AFTSS` / `sheldon`,
Fire OS 7.0, build `PS7712.5370N`, Android 9 / API 28, `armeabi-v7a`.
Other Fire OS 7 sticks should be similar; check your own device before changing anything.

> ⚠️ **Amazon's own launcher (`com.amazon.tv.launcher`) is part of the firmware.**
> It cannot be disabled, uninstalled, force-stopped or deleted without root, and
> trying to damage it can brick the stick or break Widevine (Netflix/Prime Video).
> This guide *covers* it rather than removing it. Root is not needed and not recommended.

---

## What you need

- A computer with [Android platform-tools](https://developer.android.com/tools/releases/platform-tools) (`adb`) installed.
- The TV on the same network, with **ADB / USB debugging** enabled in
  *Settings → Developer Options* (on Fire OS: tap *About* → *My Fire TV* → *Developer Options*).
- Your TV's local IP address (in *Settings → Network*, or find it with `arp -a`).
- A USB drive + the "Apps from Unknown Sources" / Downloader tool if you prefer sideloading from the TV,
  but this guide pushes APKs from the computer.

**Never publish your real IP, Wi‑Fi name, account email, or device serial.** All addresses
below are examples only.

Set your address once per terminal session:

```bash
export TV_HOST=192.168.1.50          # <-- replace with YOUR TV's IP
adb connect "$TV_HOST" >/dev/null
TV="adb -s ${TV_HOST}:5555"

$TV shell getprop ro.product.model    # confirm you are talking to the right device
$TV shell getprop ro.build.display.id
```

---

## 0. Back up first (do not skip)

```bash
mkdir -p backup shots
$TV shell pm list packages           > backup/00-packages.txt
$TV shell pm list packages -d        > backup/00-disabled.txt
$TV shell getprop                    > backup/00-getprop.txt
$TV shell settings list global       > backup/00-settings-global.txt
$TV shell screencap -p /sdcard/00-before.png
adb -s ${TV_HOST}:5555 pull /sdcard/00-before.png backup/
$TV shell rm /sdcard/00-before.png
```

Keep these private — they contain device identifiers. To share a screenshot, crop/blur
any Wi‑Fi name, email or device name first.

---

## 1. Download the three apps (official sources only)

| App | Purpose | Official source |
|---|---|---|
| Projectivy Launcher | The replacement launcher | https://github.com/spocky/miproja1/releases |
| Home on Fire | Redirects the physical Home key | https://github.com/toolicious/home-on-fire/releases/latest |
| Material Files | File manager for copying Projectivy's backup | https://github.com/zhanghai/MaterialFiles/releases |

**Pick a Projectivy build compatible with your stick.** For Android 9 / `armeabi-v7a`,
use the universal/arm-v7a variant (a "12L+"-only build will not install). The tested
version here is **4.71**; newer releases exist, so check the release notes.

Verify the downloads before installing:

```bash
shasum -a 256 *.apk
keytool -printcert -jarfile ProjectivyLauncher-4.71.apk | grep -E 'Owner:|SHA256:'
```

Expected for the tested files:

| File | SHA-256 | Signer |
|---|---|---|
| ProjectivyLauncher-4.71.apk | `6818fc2db44411a605ca4d7067fb9d7227aaef2414cff42de58fe13e9321b47a` | `CN=Despesse Mickael` |
| home-on-fire.apk | `87403c961264cc2e36e53cf571777ec20705eb87f46794cb0ac667135a98d9fe` | `CN=Home on Fire` (toolicious) |
| MaterialFiles-1.7.5-fdroid.apk | `2fe900bf43d725b655008d438f5ca46d0da0f301e3784403b5b96c3fc2df6e8a` | `CN=FDroid` |

Install them:

```bash
$TV install -r apks/ProjectivyLauncher-4.71.apk
$TV install -r apks/home-on-fire.apk
$TV install -r apks/MaterialFiles-1.7.5-fdroid.apk

$TV shell pm grant io.github.toolicious.homeonfire android.permission.WRITE_SECURE_SETTINGS
```

---

## 2. Configure the Home redirect (use the remote, on the TV)

Open **Home on Fire** and set:

1. **Choose target app → Projectivy Launcher**
2. **Replace Home button → ON**
3. **Launch on boot → ON**
4. **Loading animation → ON** (covers the Fire OS app-switch delay)

Then verify from the computer:

```bash
$TV shell settings get secure enabled_accessibility_services
# expect: io.github.toolicious.homeonfire/.HijackService

$TV shell dumpsys accessibility | grep -i "Home on Fire"
# expect a bound "Home on Fire Service" line
```

Press the **physical Home button** on the remote. On Fire OS 7 you will see Amazon's
home for roughly 5–7 seconds, then Projectivy. That delay comes from Android's
app-switch lock and cannot be removed without root.

> Launcher Manager Mini is an older alternative hook. It can be left installed as a
> backup, but Home on Fire is the one doing the work here. Projectivy's own
> "Override current launcher" accessibility service did **not** bind on this firmware.

---

## 3. Debloat and stop tracking — in small batches

The lists in `lists/` contain package names only. **Disable, never uninstall.**
Run one batch at a time and check the TV between batches.

```bash
export TV_HOST=192.168.1.50
scripts/disable.sh lists/A-ads-telemetry.txt
# check the TV: Wi-Fi, remote, streaming apps still fine?
scripts/disable.sh lists/B-unused-apps.txt
scripts/disable.sh lists/D-store-voice.txt
scripts/disable.sh lists/E-privacy-recheck.txt
```

What the batches do:

- **A** — ads, sponsored rows, shopping, telemetry/metrics, notice banners.
- **B** — preloaded Amazon apps that are not streaming apps.
- **D** — Appstore UI and Alexa voice. (`com.amazon.venezia` is protected and stays enabled.)
- **E** — re-disables Alexa (`vizzini`) which Fire OS re-enables at boot.

Some tracking packages are firmware-protected and refuse `pm disable-user`.
Block their background execution and data instead:

```bash
for p in com.amazon.venezia com.amazon.ftvads.deeplinking \
         com.amazon.device.metrics com.amazon.client.metrics; do
  $TV shell cmd appops set "$p" RUN_IN_BACKGROUND ignore
  $TV shell cmd appops set "$p" RUN_ANY_IN_BACKGROUND ignore
  uid=$($TV shell dumpsys package "$p" | tr -d '\r' | grep -m1 'userId=' | sed 's/.*userId=//; s/ .*//')
  [ -n "$uid" ] && $TV shell cmd netpolicy add restrict-background-blacklist "$uid"
done
```

Expect these consequences: Appstore installs/updates and licensing checks fail,
and the remote microphone / voice search does nothing. Existing apps keep working.
For stronger privacy, also block `*.amazon-adsystem.com` and Amazon OTA endpoints
at the router/DNS level.

---

## 4. Contain OTA updates

```bash
$TV shell pm disable-user --user 0 com.amazon.tv.forcedotaupdater.v2

for p in com.amazon.device.software.ota com.amazon.device.software.ota.override; do
  $TV shell cmd appops set "$p" RUN_IN_BACKGROUND ignore
  $TV shell cmd appops set "$p" RUN_ANY_IN_BACKGROUND ignore
  uid=$($TV shell dumpsys package "$p" | tr -d '\r' | grep -m1 'userId=' | sed 's/.*userId=//; s/ .*//')
  [ -n "$uid" ] && $TV shell cmd netpolicy add restrict-background-blacklist "$uid"
done
```

The OTA pair is protected; `pm disable-user` and `force-stop` are refused, which is
why appops/netpolicy are used.

---

## 5. Keep the tools running (the "always on" step)

Root/system-user is not available on this firmware. The closest safe equivalent is
exempting our tools from battery optimisation and background restrictions:

```bash
for p in io.github.toolicious.homeonfire com.spocky.projengmenu \
         flar2.homebutton eu.faircode.netguard me.zhanghai.android.files; do
  $TV shell cmd appops set "$p" RUN_IN_BACKGROUND allow
  $TV shell cmd appops set "$p" RUN_ANY_IN_BACKGROUND allow
  $TV shell dumpsys deviceidle whitelist +"$p"
done

$TV shell dumpsys deviceidle whitelist | grep -E 'homeonfire|projengmenu'
```

---

## 6. Back up your Projectivy setup

1. In Projectivy: **Settings → Backup** and export the config.
2. Open **Material Files** and copy that exported file somewhere safe
   (your computer, a USB drive, or a non-cleared app folder).
3. Keep the APK of the exact Projectivy version too — `adb install -r` cannot
   downgrade, so an old APK is needed to roll back.

---

## 7. Reboot and verify

```bash
$TV shell reboot
```

Wait for ADB to come back, then:

```bash
adb connect "$TV_HOST"
$TV shell dumpsys accessibility | grep -i "Home on Fire"     # service bound
$TV shell dumpsys package com.spocky.projengmenu | grep versionName
$TV shell dumpsys wifi | grep -m1 "Wi-Fi is"
$TV shell pm list packages -d | wc -l                        # disabled count
```

Press Home on the real remote once more to confirm the redirect survived the reboot.

**If a thermometer icon appears after boot** it is Fire OS's thermal warning. If it
clears on its own, nothing to do. If it stays, unplug the stick for ~10 minutes and
improve ventilation — never disable thermal protection.

---

## Undo everything

```bash
scripts/restore.sh lists/E-privacy-recheck.txt
scripts/restore.sh lists/D-store-voice.txt
scripts/restore.sh lists/B-unused-apps.txt
scripts/restore.sh lists/A-ads-telemetry.txt

# OTA
$TV shell pm enable --user 0 com.amazon.tv.forcedotaupdater.v2
```

Restore scripts only re-enable packages. They do not remove sideloaded APKs; uninstall
those from the TV's Settings if required.

---

## Known limits

- Amazon's home still appears briefly on Fire OS 7. It cannot be fully suppressed non-root.
- `com.amazon.venezia`, `com.amazon.ads.video`, `ftvads.deeplinking`, `device.metrics`
  and `client.metrics` are protected — only their background activity can be limited.
- Alexa is re-enabled by Fire OS on reboot; re-run list **E** after each reboot if needed.
- Video/moving wallpapers were intentionally skipped (Projectivy Premium or a `firehome`
  fork is a separate project).
- ADB stays enabled here by choice. For daily use, turn ADB debugging off in Developer
  Options and reboot; turn it back on when you need to manage the stick.

---

## Credits

The debloat approach and the "disable, never uninstall / back up first" safety rules
are adapted from the excellent [cleanyourtv](https://github.com/Gathin23/cleanyourtv)
project (MIT). Projectivy is by spocky, Home on Fire by toolicious, Material Files by
zhanghai. This tutorial is released under the MIT license; see [LICENSE](LICENSE).
