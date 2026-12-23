# Project Earth P02 · Green Belt Trail and graphics diagnostics

**LumineerCo | 23 December 2026 | Version 0.6.0-p02**
Baseline: commit 58d9de10ef065508aa9b536699dd93930853fa3d (production/p01-save-recovery).
Tested with Godot 4.8 stable, GL Compatibility, Android ARM64 release export, Android build tools 36.1.0, Java 21. All work used no paid services.

## What is playable
Noida Sector 63 now has a fictional green-belt landscape within the existing mapped park: two joined tan walking paths, a pond with bird hide and observation deck, a covered garden pavilion, benches, signs and night lights. The pond and solid posts cannot be walked through. Two birds now circle the hide; the existing species/journal and first-time XP rules remain intact. A garden break takes 30 game minutes and restores up to 35 stamina and 15 energy, bounded by existing limits; no money, health or food is awarded. Walk up to a turquoise marker to use it. Nonlocal interactions and interactions while driving are denied.

### Getting there
Start or import a Noida game; Phone → Book auto → Green belt (5 game credits). Use the park's interaction → Explore Green Belt Trail. Walk along the tan paths to Bird hide or Garden pavilion; local map marks trail stops with mint rings. Take a bird observation or garden break with the usual gold interaction button. The story and island campaigns still work.

## Graphics controls
Pause → Settings → Graphics (Noida only): Eco, Balanced, High. They apply camera draw distances 155/205/248m, shadow distances 24/36/48m, rain instances 110/260/410, and the existing 68/85/100% 3D scaling setting. Eco retains disabled sun shadows; rain and wet roads remain. Actual FPS improvement depends on the device and rendering backend; no unsupported FPS guarantee. Settings → Diagnostics exposes live engine, renderer, FPS, viewport, 3D scale, draw counts, memory if available, and camera range. No telemetry, location reporting or new network call was added.

## Save / Android safety
Save schema v5 and stable campaign IDs are unchanged. No new required field; original map location remains in its existing bounds. Old saves that happen to lie inside new solid geometry are moved to the existing safe dispatch point, with ownership/progression preserved. Both P01 campaign slots were created by the actual P01 baseline and opened/written by P02 in an isolated profile. Export the private backup from P01, keep P01 installed, then use P02's Backups → Choose a backup to restore, inspect and confirm. The test APK uses separate application ID co.lumineer.projectearth.p02 and an ephemeral test signer, not P01's signing key; it cannot read P01 private storage or upgrade P01 in place. Future updates with different signing keys may also require a new test ID. Never uninstall an old build before exporting your progress. Commercial publishing and payment integrations remain on hold.

## Automated verification
| Check | Result |
|---|---|
| P01 baseline gameplay | 1575 passed, 0 failed |
| P02 gameplay (real scene, input callbacks, path/physics movement, both campaigns, trail, HUD diagnostics and graphics settings) | 1718 passed, 0 failed |
| P02 resource scan | 117 resources, 0 failures (before adding independent migration fixture) |
| Recovery interrupted writer / recovery suite | 64 + 262 passed, 0 failed |
| Actual P01-generated v5 saves → P02 | Both slots read, names/cash/coordinates preserved, resaved and reloaded |
| Merchant simulation tests | 5 passed; no real payments |
| Android APK | ARM64 only, release/non-debuggable, APK v2/v3 signatures, 16 KiB alignment, integrity/asset check, package/version verified; only Internet permission from previous optional weather feature |

Evidence: included concise verification and package logs. APK SHA-256: 8dc07388e4e11521b361c9aea133fc1abd3695304c7b2d84073e216498af2625. No emulator/runtime installation or physical Android render/performance verification in this pass. Headless tests validate state/control behavior, not visual polish, thermal load, device FPS, native picker or GPU behavior. Local display initialization failed, so no misleading gameplay screenshot is supplied.

## Reproduce
Run `bash game-client/tools/verify.sh` using Godot 4.8. The Journey suite touches actual controls and walks grid routes to both new sites, checks pond collision, correct time/energy and no cash award, and saves/reloads. P02Migration.gd/.tscn can seed both slots through a matching P01 checkout then validate them through P02 using shared isolated XDG directories. For APK export use `game-client/tools/build_android_alpha.sh /absolute/new.apk` with matching 4.8 templates, SDK platform 36, build tools 36.1.0, platform-tools and command-line tools on the system. A user-managed keystore can be supplied for future managed releases. Never publish private signing credentials.

## Next phase
Physical-device test: install P02 separately, import private synthetic backup, navigate the pond/pavilion at Eco/Balanced/High, rotate/restart/resume, review Diagnostics and report FPS/device/temperature; verify touch and existing campaign. Then expand beyond the current district with a separately versioned countryside/canal regional pack and streamed travel, not an unsupported Earth-wide map claim.
