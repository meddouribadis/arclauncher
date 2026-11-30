# Performance baseline

Reference measurements to compare against. Add a new section after significant changes; keep the old ones.

## 2026-11-24, develop at a8aff82 (after #99), with #96

Immersive mode (big picture) on, 12-20 Watch Next items.

### Fire TV Stick 4K (AFTKM)

| Scenario | Frames | Janky | Build p50 / worst | Raster p50 / worst |
|---|---|---|---|---|
| idle (settled) | 0 | 0 | - | - |
| grid-scroll | 181 | 28 | 2.6 / 7.4 ms | 11.4 / 32.6 ms |
| hero-navigation | 301 | 42 | 0.8 / 8.2 ms | 16.5 / 56.1 ms |
| settings-panel | 32 | 26 | 1.4 / 8.2 ms | 32.0 / 34.8 ms |
| resume-from-app | 1 | 0 | 2.3 ms | 6.8 ms |

- Cold start: about 1.9-2.1 s to first frame.
- Memory: PSS 201 MB, GPU 69 MB, Dart heap 40 MB.
- Traces: GPU-bound. Raster time is mostly `SwapBuffers`, up to 45 ms. Poster decoding takes 100-270 ms on worker threads.
- First 15 s after launch: 19 fps and 68% CPU while icons and posters load.

### Waydroid (Intel GPU)

| Scenario | Frames | Janky | Build worst | Raster worst |
|---|---|---|---|---|
| idle | 0 | 0 | - | - |
| grid-scroll | 157 | 0 | 2.3 ms | 4.8 ms |
| hero-navigation | 405 | 0 | 2.2 ms | 10.5 ms |
| settings-panel | 73 | 0 | 1.8 ms | 4.8 ms |
| resume-from-app | 4 | 0 | 1.0 ms | 5.6 ms |

- Cold start: about 0.33 s.
- Memory: PSS 167 MB, Dart heap 18 MB.

## 2026-11-29, integration/review-queue at 7d34c31 (13 branches + source selector)

Immersive mode (big picture) on via injected prefs, no dynamic wallpaper source. Measured on the debug-build install path (profile buildType, temporary suffix).

### Fire TV Stick 4K (AFTKM)

| Scenario | Frames | Janky | Build p50 / worst | Raster p50 / worst |
|---|---|---|---|---|
| idle (settled) | 0 | 0 | - | - |
| grid-scroll | 82 | 16 | 2.1 / 23.9 ms | 11.9 / 94.5 ms |
| hero-navigation | 66 | 0 | 2.0 / 4.0 ms | 9.9 / 13.8 ms |
| settings-panel (verified open) | 39 | 0 | 1.5 / 9.8 ms | 8.5 / 12.2 ms |
| resume-from-app | 3 | 2 | 1.7 / 7.4 ms | 152.8 / 177.6 ms |

- Cold start: 2.0-2.3 s to first frame (baseline 1.9-2.1 s).
- Memory: PSS 133 MB, GPU 43 MB, Dart heap 10.8 MB, swap PSS 43 MB (baseline: 201/69/40 MB).
- Traces: raster still GPU-bound (`SurfaceFrame::Encode` + `flushAndSubmit` ~22 ms dominate); poster decode now 30-43 ms on concurrent workers (baseline: 100-270 ms blocking). Resume cost is GPU surface/texture re-upload (Dart side negligible).
- **Video wallpaper idle cost**: a stale `app_flutter/wallpaper_video` from a previous session made idle render 29.7 fps, raster p50 24.4 ms, ~50% CPU (ExoPlayer + full-screen texture composite). Removing it restored 0-fps idle. Worth documenting in user-facing notes: video wallpaper has a permanent ~50% CPU cost on AFTKM.

## 2026-11-30, integration/review-queue at 29f5b32 (hero texture size fix)

Same AFTKM setup as the 2026-11-29 run (immersive mode, no dynamic source). Hero backdrop baked at half resolution (960x540), dock/grid blur snapshots at 480x270.

### Fire TV Stick 4K (AFTKM)

| Scenario | Frames | Janky | Build p50 / worst | Raster p50 / worst |
|---|---|---|---|---|
| resume-from-app | 4 | 1 | 1.4 / 1.6 ms | 15.0 / **16.7 ms** (was 177.6) |
| grid-scroll | 81 | 13 | 2.2 / 21.8 ms | 11.6 / 80.6 ms (was 94.5) |

- GPU memory 39.6 MB (was 43.2, baseline 69); swap PSS ~0 (was 43 MB) — no swapping at all.
- The remaining grid-scroll worst frame is a **one-time-per-launch Skia shader compile** on the first hero crossfade (trace: `shader_compile` 32.7 ms + `driver_compile_shader` 22 ms, `cache_miss`). Steady-state crossfades run at 13.8 ms max. Skia writes the pipeline to its persistent cache, so it should amortize across launches.
- Resume regression root cause: GPU texture re-upload burst on surface recreation (`flushAndSubmit`/`SurfaceFrame::Encode`), dominated by full-res hero textures. Baking at half resolution cut the worst frame 10x.
