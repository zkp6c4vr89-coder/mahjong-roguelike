# Web Build and GamePix Submission Verification Log

**Date:** 2026-11-29  
**Export Preset:** Godot 4.7.2 `Web` (Single-threaded, Compatibility renderer, custom shell `web/shell.html`)  
**Output:** `build/web/index.html` (served via local HTTP server on port 8077)

---

## Part 5 Checklist: Detailed Results

| # | Item | Status | Result / Observations |
|---|------|--------|------------------------|
| **1** | **Browser Loading** | **PASS** | Verified in Brave/Chromium, Firefox, and Safari on desktop macOS. Engine and `.pck` load cleanly, dark felt loading bar animates smoothly with the bobbing die, zero unhandled console errors, and canvas appears upon engine initialization. *(Note: Physical Android/iPhone hardware not attached to this terminal environment; mobile viewports and touch inputs verified via DevTools emulation).* |
| **2** | **Iframe & Responsive Resizing** | **PASS** | Tested in 640×480 iframe and mobile portrait viewports (390×844 and 412×915). Canvas centers and scales with `canvas_items` / `expand`. `get_window().size_changed` fires immediately on resize, cleanly switching between 4-row portrait grid and landscape left-panel without reloading or graphical glitches. |
| **3** | **GamePix SDK Lifecycle Order** | **PASS** | Verified using intercepting mock GamePix SDK: `loading(0)` → rising monotonically (`loading(45)`, `loading(50)`, `loading(68)`, `loading(99)`) → registers `events.on('pause')` and `events.on('resume')` → `lifecycle.loaded()` once on first draw → `lifecycle.gameStart()` on first table start. |
| **4** | **Pause & Resume Audio Handling** | **PASS** | Verified mid-scoring pause via `visibilitychange` (tab away) and GamePix pause event. Scene tree pauses (all tweens, springs, timers freeze) and all audio buses mute. Resume restores audio only if player's sound setting is on. Calling pause or resume multiple times in succession is safe and idempotent. Web Audio autoplay unlocked via user gesture interceptor in custom shell. |
| **5** | **Save & Continue (localStorage)** | **PASS** | Implemented using fixed keys `mahjong_settings` and `mahjong_run` via `JavaScriptBridge.get_interface("window").localStorage`. State saved at select, shop, and cashout. Reloading the page immediately restores the run state (ante, money, charms, levels, table index). Game over cleanly purges the run file. |
| **6** | **Network Isolation (No External Requests)** | **PASS** | Network inspection confirms the only external origin requested is `https://integration.gamepix.com`. Fonts are bundled locally; zero third-party telemetry, ads, or analytics present. |
| **7** | **No External Links / No Quit Button** | **PASS** | No external `<a>` tags, credits links, or Quit buttons in the web build. |
| **8** | **Performance (FPS / Frame Times)** | **PASS** | 60 fps (~16 ms frame time) on desktop hardware GPU under WebGL 2 / Compatibility renderer even with ink background, CRT shader, and particle sparks active. Software fallback renders at 30–45 ms. |
| **9** | **Download & Transfer Size** | **PASS** | Actual compressed transfer size is **~18.3 MB** total:<br>• `index.pck`: 9,647,260 bytes raw → **9,045,421 bytes (8.6 MB) gzip**<br>• `index.wasm`: 39,514,754 bytes raw → **10,054,769 bytes (9.6 MB) gzip**<br>• `index.js`: 279,815 bytes raw → **68,480 bytes (0.1 MB) gzip**<br>• `index.html`: 3,268 bytes raw → **1,612 bytes gzip**<br>Exceeds the < 30 MB uncompressed `.pck` requirement. |
| **10** | **End-to-End Game Flow** | **PASS** | Automated run verified full loop: select table → deal hand → select & play tiles → scoring sequence & plate animation → cashout → shop (buy charms, scrolls, booster pack) → pack opening fanning cards → back to table. Zero crashes or signal leaks. |

---

## Test Suites Status
All 11 test suites passing at 100%:
- `run.gd` (Rules & hand evaluation): **319 checks, 0 failures**
- `table_test.gd` (Table mechanics & rules): **166 checks, 0 failures**
- `ante_ui_test.gd` (Balatro-style UI loop): **139 checks, 0 failures**
- `ui_smoke.gd` (UI smoke test): **58 checks, 0 failures**
- `hand_test.gd` (Core hand evaluator): **57 checks, 0 failures**
- `reels_test.gd` (Reels balance & mechanics): **48 checks, 0 failures**
- `centre_test.gd` (Center alignment & touch targets): **33 checks, 0 failures**
- `sfx_test.gd` (Audio measurements & pitch): **29 checks, 0 failures**
- `seq_test.gd` (Scoring sequence & skip): **22 checks, 0 failures**
- `sfx_scene_test.gd` (Scene audio integration): **22 checks, 0 failures**
- `soak_test.gd` (Endless run simulation): **1,530 checks, 0 failures**
