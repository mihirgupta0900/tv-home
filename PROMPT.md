# The prompt

**First, on the TV:** Settings → System → About → press OK on **Build** 7 times → back → Developer
options → turn on **USB debugging**. Keep the TV on, on the same Wi-Fi as your computer.

Then paste this into Claude Code (works on Android TV / Google TV, not Samsung, LG or Fire TV):

```text

GOAL
Make my Android TV / Google TV faster and less ad-filled, safely and reversibly:
(1) disable manufacturer/Google ads, telemetry and junk WITHOUT uninstalling anything,
(2) install a fast, minimal, Apple-TV-style home screen (dock + rotating nature wallpapers),
(3) keep everything restorable via a script.

CONTEXT
- My TV is on the same Wi-Fi as this machine.
- macOS. If `adb` is blocked or missing, use the `adb-shell` Python package
  (check it supports Android 11+ wireless `pair`; if not, platform-tools may be
  needed only for the pairing step).
- Known lessons from others:
  * On Google TV, disable `com.google.android.tungsten.setupwraith` or it hijacks
    the Home button.
  * Test the Home button from INSIDE an app, and also after a reboot.
  * Some OEM packages bootloop or wedge setup when disabled.

SAFETY CONTRACT (non-negotiable)
- NEVER uninstall. Only `pm disable-user --user 0 <pkg>` (reversible via `pm enable`).
- NEVER disable Play Services, the OTA/update path, or the device setup path.
- Keep ADB reachable at all times so you can recover.
- Change ONE package (or a small batch) at a time. After each batch, confirm the
  TV still boots and Home still works. If not: stop, re-enable that batch, report.
- Do not proceed past a GATE without my explicit "yes". Ask, then wait.

WORKFLOW — stop and report at every GATE

PHASE 0 — DISCOVER (no changes)
- Find the device on the network (try `adb devices`, `adb mdns services`, and a
  port-5555 scan if needed).
- Before connecting, tell me how to ENABLE Developer options + network/wireless
  debugging on the TV, and wait for me to confirm it's on. I will accept the
  on-screen RSA fingerprint and, on Android 11+, read you the pairing code.
GATE 1: connect and report device model, Android/Google TV version, IP, and the
full `pm list packages -f` inventory. Change nothing yet.

PHASE 1 — STATE SNAPSHOT (the "backup")
Full disk images aren't possible without root, and `adb backup` is unreliable on
modern Android. So capture a restorable state snapshot:
- `pm list packages -f` + current enabled/disabled state of each package
- current default HOME activity (`cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME`)
- relevant settings you intend to touch, and the current launcher/wallpaper
Save all of it to a timestamped file. GATE 2: show me the snapshot and your
proposed allowlist/denylist of packages to disable, with a one-line reason each.

PHASE 2 — CONSENT
Ask me, and wait:
- Which apps/features I actually use (so you don't disable them).
- Which "junk/telemetry/ads" categories I want gone (recommend a safe set, mark
  anything risky).
- My favourite apps for the dock.
- Wallpaper source/licensing and rotation interval.
Propose a DENYLIST of critical packages you will never touch.

PHASE 3 — BUILD THE LAUNCHER (before touching the old home)
Build a minimal HOME app: `CATEGORY_HOME` + Leanback intent filter, app banner,
a dock of my favourites, and a rotating nature-wallpaper background (efficient —
target low-end TV hardware, no janky animations). State target SDK/version and a
rough perf budget. Provide the build + install steps.
GATE 3: install it, set it as default HOME, and prove it works — screenshot showing
the home screen and the dock, plus a short recording/frames of the wallpaper
rotating.

PHASE 4 — DEBLOAT IN A SAFE ORDER
Only AFTER the new home is verified default:
1. Disable telemetry/ads packages one batch at a time (skip anything on the denylist).
2. Disable `com.google.android.tungsten.setupwraith`.
3. Disable the OLD home/launcher and OEM ad surfaces LAST.
After each batch: confirm still boots, still reaches Home, Home button works from
inside an app.
GATE 4: report each batch's before/after and screenshots/behavioral proof.

PHASE 5 — VERIFY BEHAVIOR (screenshots are spot checks, not proof)
Confirm each: cold boot reaches my launcher; dock launches apps; wallpaper rotates;
Home from inside an app returns to my launcher; double-Home doesn't break; Home
still works after reboot (default HOME often resets); no promo/ad row appears
after navigating around. Note: DRM/secure content screenshots black — use
navigation + observation there.

PHASE 6 — RESTORE SCRIPT + CLEANUP
Produce a runnable restore script that: re-enables every disabled package,
restores the original default HOME activity and any settings you changed, and
turns network debugging back OFF (leaving port 5555 open on Wi-Fi is a security
risk). Test the restore path (dry-run or on one package) and show me the output.
Final report: what changed, what was skipped and why, and how to fully revert.

RULES FOR REPORTING
- Lead with what you verified vs. what you assume.
- If a step is physically mine (enable ADB, accept fingerprint, judge "junk"),
  tell me exactly what to do and wait — don't pretend to do it.
- Any bootloop / unreachable-home / failed batch => stop and restore immediately.
```

If you cloned [this repo](https://github.com/mihirgupta0900/tv-home), run Claude Code inside it. It
can reuse the launcher and scripts instead of writing them from scratch.
