---
name: profiling-arc-performance
description: Measure Arc Launcher performance on Waydroid or a real Android TV device (Fire TV Stick) in profile mode - frame build/raster times, janky frames, idle repaints, CPU, memory, cold start, and timeline traces of slow scenarios. Use when the user asks to check performance, profile the launcher, look for jank or slowness, or compare performance before and after a change.
disable-model-invocation: true
---

# Profiling Arc performance

Measure in **profile mode**, never debug: debug builds are unoptimized and their timings are misleading.

Run all commands from the repo root. The scripts in `scripts/` use `vm_service` from the project's dependencies:

```bash
D="fvm dart --packages=.dart_tool/package_config.json .cursor/skills/profiling-arc-performance/scripts"
```

## Checklist

```
- [ ] 1. Pick the device and check installed Arc packages
- [ ] 2. Build and run a profile build under a separate package name
- [ ] 3. Ask the user not to touch the remote
- [ ] 4. Run the scenarios
- [ ] 5. Trace any slow scenario
- [ ] 6. Memory, then cold start (last: it ends the session)
- [ ] 7. Clean up and report
```

## 1. Device

`adb devices -l`. Known devices (IPs may change):

| Device | Address | Notes |
|---|---|---|
| Waydroid | `<waydroid-ip>:5555` | Host Intel GPU: much faster than a TV. Finds wasted work, does not predict TV timings. |
| Fire TV Stick 4K (AFTKM) | `<fire-tv-stick-ip>:5555` | PowerVR GE9215, 1.7 GB RAM, 1080p UI. The reference low-end device. |

Waydroid: `adb connect <waydroid-ip>:5555`, `waydroid show-full-ui`, and run `adb shell wm density reset` if a previous test changed it.

List Arc packages first: `adb -s <device> shell pm list packages | rg omeda`. The user's release `com.omeda.arc` is signed with a different key than local builds; **`flutter run` uninstalls it (and its data) on a signature mismatch**. Step 2 avoids that.

## 2. Profile build under `com.omeda.arc.profile`

Temporarily add to `buildTypes` in `android/app/build.gradle` (never commit it):

```groovy
        profile {
            applicationIdSuffix '.profile'
        }
```

Then run in the background and wait for the VM service URL:

```bash
fvm flutter run --profile --flavor play -d <device> 2>&1 | tee /tmp/arc_profile.log
rg "VM Service on .* is available at" /tmp/arc_profile.log
```

Convert `http://127.0.0.1:PORT/TOKEN=/` to `U=ws://127.0.0.1:PORT/TOKEN=/ws`.

A fresh install has default settings. Scenarios that need Watch Next or immersive mode (big picture) require the user to enable them, or reuse an install where they are enabled. On Waydroid, Jellyfin publishes Watch Next; Plex uses Google Engage there and shows nothing. On Fire OS, Plex does publish.

## 3. Ask the user not to touch the device

Manual input during a capture invalidates it. Before an idle capture, check the screen is static: compare `adb exec-out screencap -p | md5sum` before and after.

## 4. Scenarios

`frame_capture.dart <U> <seconds> <label>` records every frame. Drive keys in parallel with `adb shell input keyevent`:

```bash
K="adb -s <device> shell input keyevent"
(sleep 1; for i in $(seq 1 10); do $K KEYCODE_DPAD_RIGHT; sleep 1.0; done) & $D/frame_capture.dart $U 13 hero-navigation; wait
```

| Scenario | Keys | Duration |
|---|---|---|
| idle | none. Wait at least 30 s after launch: icons and posters loading are not idle | 15-20 s |
| grid-scroll | DOWN x5 (0.6 s), RIGHT x6 (0.4 s), UP x5 (0.6 s) | 14 s |
| hero-navigation (immersive) | focus Watch, then RIGHT x10 (1 s apart) | 13 s |
| settings-panel | UP to the gear, ENTER, DOWN x5, BACK | 9 s |
| resume-from-app | `am start -n <other app activity>`, wait 5 s, `am start -n com.omeda.arc.profile/com.omeda.arc.MainActivity` | 15 s |

For resume, get the other app's activity with `cmd package resolve-activity --brief -c android.intent.category.LEANBACK_LAUNCHER <pkg>`; `monkey` launches are unreliable. Take a screenshot after each scenario to confirm the keys did what was intended.

CPU during idle: `adb shell top -b -n 1 -o PID,%CPU,RES,NAME | rg omeda`.

## 5. Trace slow scenarios

When a scenario has janky frames, record a timeline while replaying it:

```bash
$D/timeline_capture.dart $U 7 'K="adb -s <device> shell input keyevent"; sleep 1; for i in 1 2 3; do $K KEYCODE_DPAD_RIGHT; sleep 1.5; done'
```

It prints the slowest events by thread. Reading it:
- `[1.raster] AndroidContextGL::SwapBuffers` dominating `GPURasterizer::Draw`: GPU-bound (fill rate, full-screen layers, blur). Reduce layers or blending, not Dart code.
- `GrDirectContext::flushAndSubmit` high: too many draw commands or offscreen layers.
- `[1.ui] BUILD` / `LAYOUT` / `PAINT` high: Dart-side work; look at rebuilds.
- `ImageFromCompressedData` on worker threads: image decoding. It delays images but does not freeze the UI.

## 6. Memory, then cold start

```bash
$D/mem_capture.dart $U
adb -s <device> shell dumpsys meminfo com.omeda.arc.profile | rg "TOTAL PSS|Graphics|GL mtrack"
```

Waydroid does not report GPU memory (it shows as "Unknown").

Cold start ends the profiling session, so do it last:

```bash
for i in 1 2 3; do adb -s <device> shell am force-stop com.omeda.arc.profile; sleep 2; adb -s <device> shell am start -W -n com.omeda.arc.profile/com.omeda.arc.MainActivity | rg TotalTime; sleep 5; done
```

## 7. Clean up and report

- `git checkout -- android/app/build.gradle`, then confirm `git status` is clean.
- Stop `flutter run` if it is still running.
- Leave `com.omeda.arc.profile` installed for a later comparison, or remove it with `adb uninstall com.omeda.arc.profile`.

Report one table per device, with frames, janky frames (build or raster over 16.7 ms), and p50 and worst build and raster times. Say which numbers come from Waydroid, which is not representative of TV hardware. Compare with [baseline.md](baseline.md) and add the new results there when they are a useful reference.
