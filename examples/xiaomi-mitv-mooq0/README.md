# Xiaomi Mi TV — MiTV-MOOQ0 (`croods`), Android 10 (SDK 29)

Tested 2026-12. Replaced the stock Google TV launcher with `launcher/` (dock: Prime Video, Hotstar,
YouTube, Netflix; wallpaper every 30s; Live TV = `com.mediatek.wwtv.tvcenter`) and disabled 17 packages.

## Restore

```bash
STOCK_LAUNCHER=com.google.android.tvlauncher/.MainActivity \
  tools/restore.sh examples/xiaomi-mitv-mooq0/debloat.txt
```

This re-enables every package, brings back `com.google.android.tvlauncher`, and makes it home again.
To also remove the custom launcher: `adb shell pm uninstall com.mihir.tvhome`.

## Notes

- `cmd package set-home-activity` alone is a no-op on this firmware; the stock homes must be
  disabled (they're all in the list) for a third-party launcher to win the HOME key.
- Xiaomi's `com.mitv.tvhome.*` suite is not registered as HOME but auto-starts on boot and covers
  the launcher; it must be disabled too or Home works only until the first reboot.
- Build the launcher with build-tools 35 `d8` (build-tools 34 `d8` + JDK 24 fails on anonymous
  inner classes), and lower `--min-sdk-version` to 29 for Android 10.
- Re-enable wireless debugging off afterwards: Developer options → Network debugging → off.
