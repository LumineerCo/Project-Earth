# Project Earth • The First Crossing

**LumineerCo | Production record 01 | 12 December 2026 | Offline alpha 0.1.0**

**Release decision** — Suitable for an opt-in offline playtest. Hold the public store release. The Linux build passed native input and saving. The web build resumed a saved job in WebKitGTK. Physical Android, Windows and broader browser acceptance remain open.

[Start playing](PLAYER-GUIDE.md) · [Build fingerprints](docs/SHA256SUMS) · [Test instructions](game-client/tests/README.md) · [Original stage index](Plan%20Docs/Stages.md)

![The opening ferry scene rendered by the game](docs/screens/title.png)

## 1. Product decision

The target in the original plans is a persistent Earth-inspired life simulation. This build tests a smaller question. Can a new player earn a first paycheck, cross between places, make a lasting change and come back after saving? The campaign has an ending and retains the sandbox after it.

The team names below describe responsibilities for LumineerCo. They do not imply independent approvals, external playtesters or hired staff. No paid services, purchases, ads, player accounts, telemetry, store submissions or external announcements were used.

| Decision owner | Choice for this build | What would change the decision |
|---|---|---|
| Product | Original ferry recovery story across the four named regions. Each is a compact 120 × 120 unit island with ten service points. | If players cannot recognize locations without reading labels, add distinct streets and landmarks before expanding area. |
| Art and engineering | Procedural 3D blocks, shared meshes, orthographic camera, one region resident at once. | Profile on target phones and PCs. Increase visual density only within measured budgets. |
| Design | No time limit or permanent death. Free rescue, clinic, charger and crew flights. | If travel feels trivial, test optional challenges while preserving a free recovery route. |
| Operations | Offline single-player, local saves, no accounts. | Co-op requires replicated state, connection recovery, moderation and ongoing service capacity. |
| Business | Free alpha. No monetization commitments. No real currency value. | Collect usability and replay evidence before estimating demand, headcount, revenue or hosting spend. |

## 2. Research log and traceability

The starting point was public commit [977d1b0](https://github.com/LumineerCo/Project-Earth/tree/977d1b0fe3c7af550b1cdfe572114d23ced26ab0). The repository has 64 files under Plan Docs. The review used the stage overview, production bible, first-city integration criteria, gameplay checklist, expansion requirements and release plan. The checkmarks in those plans describe intended outcomes. A filename count cannot establish whether a system works.

| Question | Evidence and resulting action |
|---|---|
| Why did the prototype fail? | A clean engine import rejected the unquoted ForwardPlus value at project.godot line 11. Fixing it revealed conflicting class names, invalid references, initialization errors and duplicate local declarations. Reproduced in Godot 4.7.2. |
| How should repeated geometry render? | [Godot MultiMesh guidance](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html) explains the draw-call and culling trade-off. Group repeated boxes by lot and keep moving actors separate. Profile draw calls on devices before claiming a frame-rate target. |
| How will players read a busy street? | [Game Accessibility Guidelines on contrast](https://gameaccessibilityguidelines.com/provide-high-contrast-between-text-ui-and-background/) informed dark text surfaces, labels alongside color, numbered destinations and interaction prompts. Render review exposed a notification overlap and low-contrast help text. Both were revised. |
| How do we detect a failed build? | [Godot command-line reference](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) informed engine import and export jobs. The test wrapper fails on errors in logs and missing completion markers as well as nonzero exits. |
| How are builds distributed? | Followed [Android export guidance](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) for the testing package and [web export guidance](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) for the HTTP-served, single-thread bundle. Keep production signing credentials separate. |
| What ships with the engine? | [Godot distribution guidance](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) informed the credits page. The engine exposes its licenses and third-party notices in the game. The desktop and web archives also contain Godot-Notices.txt. |

## 3. Production sequence

| Step | Work and checkpoint |
|---|---|
| 01 • Intake | Confirmed repository, default branch and base revision. Inspected working notes, roadmap, existing tests, stage data and validation workflow. Created the production/nova-city integration branch. |
| 02 • Reproduction | Ran an unmodified engine import and launch. Logged the broken configuration and missing singleton registrations. The old workflow checked file readability rather than parsing GDScript. |
| 03 • Stabilization | Corrected engine feature declarations, renderer, broken scene and item resource syntax, invalid UIDs, autoload order, duplicate classes, obsolete engine calls and type inference failures. Separated the experimental district shop class from the active economy shop. |
| 04 • Boot | Replaced the incomplete demo scene builder and startup chain with a deterministic local path. The title previews Nova City with the simulation paused. Starting and continuing are separate operations. |
| 05 • Content | Created the island catalog, NPC names, landmarks, twenty journal entries, jobs, service locations and consumable resources. Added schema and overlap validation. |
| 06 • World | Built roads, curbs, crosswalks, shopfronts, trees, harbor, mountain relay, fields, boat, shadows, weather, time-driven movement and a camera that hides obstructing lots. Restricted traversal at solid lots, trunks and the coast. |
| 07 • Character | Connected walking, running, jumping, a rechargeable car, steering, storage, paint, hunger, water, stamina, health, energy, XP, skills and recovery. |
| 08 • Income | Connected four careers, route checks, taxi requirements, cancellation, job progression, bank transfers, market stock and supplies. Added wallet and inventory preflight checks. |
| 09 • Social and ownership | Added local conversations and daily greeting memory, a rentable or purchasable flat, kitchen, daily café collection conditional on work, clinic, crop growth, observations and free travel. |
| 10 • Story | Linked the first job, ferry log, lighthouse, relay, harvest and final launch. Completion unlocks the one-time bonus and continuing free roam. |
| 11 • Presentation | Implemented direct-drawn responsive HUD, map pins, phone log, bag, options, virtual stick, keyboard and mouse controls, pause, ending and a generated two-note cue. Fixed the toast and contrast defects after inspecting frames. |
| 12 • Persistence | Added snapshot version 2, validation, SHA-256 corruption detection, temporary writes, read-back, backup rotation, recovery, timed saves and focus-loss handling. |
| 13 • Regression | Compiled the resource tree, ran the original tests, built a route and economy harness, exercised malformed saves and re-entered play after credits. The first full run found the bird rotation and NPC event-name bugs. Fixed both and reran. |
| 14 • Render review | Replayed the route under the OpenGL compatibility renderer with Mesa llvmpipe. Captured ten frames at 1152 × 648. Added separate HUD surfaces, reduced overexposure, improved the dock and rechecked the frames. |
| 15 • Packaging | Verified the Godot export template archive against its SHA-512 sum. Enabled ETC2/ASTC, set an original app icon and created four export presets. Generated the test APK and desktop and web bundles outside the source tree. |
| 16 • Acceptance | Launched the native Linux export, drove real keyboard input, checked the saved job and inventory, validated Android signing and manifest, inspected the Windows payload and served the web files locally. Rechecked ZIP integrity and recorded SHA-256 fingerprints. |
| 17 • Handoff | Added a quick-start guide, screenshots, validation script, this decision record and release gates. Kept release artifacts outside Git and left main untouched for review. |
| 18 • Independent build check | Matched the branch tree to the local source. [GitHub Actions run 49011202709](https://github.com/LumineerCo/Project-Earth/actions/runs/49011202709) passed all seven steps on abca655, including a fresh editor import and the campaign verifier. |
| 19 • Browser playtest | The initial browser download returned HTTP 403. Used an installed WebKitGTK MiniBrowser with a fresh profile and local HTTP server. Started a journey, opened Dispatch, accepted Courier, moved west, paused, saved and reloaded the page. Continue restored the active destination and position. |

## 4. Runtime map

| Source | Responsibility |
|---|---|
| [Boot](game-client/scripts/core/Boot.gd) and [Game](game-client/scripts/core/Game.gd) | Scene entry, title, input, pause stack, save triggers, stamina, vehicle charge, feedback and transitions. |
| [IslandLife](game-client/scripts/campaign/IslandLife.gd) and [island catalog](game-client/data/campaign/islands.json) | One active shift, objective order, progression, local interactions, contacts, clock-based rewards and travel. |
| [IslandWorld](game-client/scripts/world/IslandWorld.gd) | Seeded geometry, visual actors, solid footprints, camera, lighting and the active region. |
| [IslandHUD](game-client/scripts/ui/IslandHUD.gd) | Hit areas and drawing share one logical 1280 × 720 landscape canvas. Menus freeze simulation time. |
| [ShopManager](game-client/scripts/economy/ShopManager.gd), [inventory](game-client/autoload/InventorySystem.gd) and [wallet](game-client/autoload/MoneySystem.gd) | Whole-credit trades, capacity checks, quantity conservation, bank limits and bounded transaction history. |
| [SaveManager](game-client/scripts/save/SaveManager.gd) | Local versioned snapshots, one backup, recovery and slot validation. |
| [Test runner](game-client/tools/verify.sh) and [campaign test](game-client/tests/Journey.gd) | Import, compile, content, UI, simulation and failure checks. |

The earlier experimental city, network and menu files remain available to developers. Compilation is the only acceptance claimed for those inactive paths. The campaign does not instantiate the earlier full-size city data or depend on an online server or SQLite.

### State and economy rules

- The clock starts at 08:00. One real second of active play advances two in-game minutes. Four seasons rotate every three game days. The clock pauses in dialogs. Flights take one game hour. A planted crop needs 40 game minutes, usually 20 seconds of active play.
- A new player starts with $500. The first courier trip pays $125. A compact EV costs $350, leaving $275 after the first shift and purchase. Higher skill levels add $10 per level up to a $100 bonus per job. One trip pays once.
- A flat costs $850, a kitchen $120, and a café $1,200. The café pays $120 once a later day and a new paid shift are both recorded. The first three landmark tasks pay $100 each, a harvest pays $80, and the farewell pays $600 once.
- All locations share the same market inventory and ownership benefits. This is an explicit simplification. The café cannot issue a second dividend by sleeping repeatedly. Waiting with a planted crop is an intended source of repeat farm income.
- The bag uses 20 slots. Stock, quantity, weight and available cash are checked before the active shop changes hands. Purchase prices round up and resale prices round down. Rejected withdrawals, deposits and removals leave balances intact.
- To avoid save identity drift, keep island order stable. One local UI slot saves into `user://saves/slot_00.json`. The envelope holds a serialized body and a digest. The digest can catch accidental corruption. A local user can edit both values. This file is unsuitable as proof of online currency.

## 5. Scope against the original stages

| Area | Working in this alpha | Remaining production work |
|---|---|---|
| 1 • World design | Fictional continuity, four named destinations and an original nonviolent campaign. | Planet geography, country rules, persistent shared simulation and a production asset pipeline. |
| 2 • Engine | Clean import, menu, movement, controls, real regression runner and platform presets. | Reproducible platform builds on supported hardware, full profiling and versioned content migration. |
| 3 • City | Compact blocks, six ambient cars, eight residents per loaded island, dispatch host, service pads and time-of-day lighting. | Original city sizes, expanded districts, natural crowds, traffic right of way, vehicle and pedestrian contact, detailed interiors and ambient audio. |
| 4 • Living | Jobs, phone, ATM, bag, market, health, property benefits, personal EV, stories and local relationships. | Detailed interiors, manual furniture placement, long-term NPC needs and memory, multiple vehicle types, full career trees and the planned combat and police systems. |
| 5 • Regions | Four interchangeable districts, flights, farm, lighthouse, relay, weather, 20 bird records, campaign completion and free roam. | Unique large cities, wilderness traversal, controllable boats, swimming, full wildlife behavior, seasonal ecology and streamed geography. |
| 5.9–5.12 • Service | Offline save and repeatable local checks. | Shared multiplayer, voice and social features, moderation, mod tools, Workshop, public beta, store review and post-launch operations. |

The birds share a stylized model. The journal selects species by region and elapsed hour. Season labels are time-based. Rain slows driving, mist affects visibility and the clock changes illumination. NPCs alternate between sidewalk motion, work and rest positions. Driving uses direct movement and a footprint check. Traffic and residents are ambient and can overlap. Jumping is visual and does not clear buildings. The camera can temporarily hide a whole building when it obstructs the avatar. Service interiors use menus.

## 6. Defects and regression evidence

| Defect or exploit | Implemented response | Recheck |
|---|---|---|
| Invalid engine settings prevented startup | Repaired project settings, initialization order and resource declarations | Clean import and native cold boot |
| Conflicting shop types and duplicate payment | One active transaction path, separate experimental class | First purchase reduces cash exactly once |
| Overweight stack, partial removal or unpaid resale | Capacity and count checks before mutation | Reject excess weight, missing items and negative quantities |
| Deposit silently discards value at a cap | Reject the entire transfer | Wallet unchanged at maximum bank balance |
| Collect wages from the wrong location or twice | Require active shift, assigned stop and car for taxi work | Attempt before arrival, on foot and again after completion |
| Fly with an unresolved local route | Block travel and offer cancellation | Attempt mid-shift and then travel after completion |
| Infinite dividends by sleeping | Require a fresh paid shift and a later date | Advance a day without work, then work and claim twice |
| Duplicate ferry bonus or early crop reward | Persist completion and compare world time | Repeat launch, attempt early harvest |
| Duplicate bird at midnight | Rotate by elapsed hours across days | Observe five times on every island |
| Conversation event resolved to a native name method | Rename enum label lookup | Talk twice on the same day and compare XP |
| Corruption or interrupted writes | Validate staged data, preserve a backup and fall back on load | Truncate primary, load preceding balance, save again |
| Toast overlap and pale control text | Limit horizontal width, add dark help strip, reduce light energy | Capture and inspect actual gameplay frames |
| False green CI | Reject script errors and missing completion markers | Run the verifier on a clean working copy |

### Measured results

| Check | Outcome | Boundary |
|---|---|---|
| Content audit | 9 JSON files parsed. All 40 service points checked. | Includes market references, overlap, district IDs and career destinations. |
| Godot resource scan | 105 resources, 0 failures | Scripts, scenes and item resources loaded inside the editor runtime. |
| Original checks | 6 core, 3 save, 5 clock. All passed. | These include initialization checks, not end-user sessions. |
| Headless campaign | 358 assertions passed, 0 failed | Includes repeated layout checks. Simulated input, path movement and direct state calls share one scenario. |
| Rendered replay | 368 assertions passed, 0 failed | Same scenario plus ten frame captures. Software rendering reported that VSync switching was unsupported. No target frame-rate claim. |
| Linux x64 | Exported game booted both headlessly and with a display. Keyboard selected courier, moved the character and saved. | Saved active job was parcel, x moved from −10 to about −12.9, wallet $500 and two apples present. No hardware GPU test. |
| Android ARM64 | Export and archive checks passed. APK v2 and v3 signatures verified. Package `co.lumineer.projectearth.alpha`, SDK minimum 24, target 36, OpenGL ES 3.0. | Debug signing only. No handset install or gameplay test. AAPT2 reports an unused themed-icon resource reference. The regular launcher and adaptive icons are present. Check launchers and clear the warning before store delivery. |
| Windows x64 | Valid PE32+ executable with embedded Godot pack and intact ZIP. | No Windows runtime, signature or SmartScreen acceptance test. |
| Web | Declared sizes matched. WebAssembly validated. All nine runtime files returned HTTP 200 with matching lengths, including application/wasm. | WebKitGTK on Linux rendered the world, accepted keyboard and mouse input and resumed the Old Town Market job at 37 m after a page reload. Touch, audible playback, a full browser restart and other browsers remain unverified. |
| Delivery | Four packages passed archive integrity checks. | Check [the four SHA-256 values](docs/SHA256SUMS) before distributing copies. |

The two campaign counts overlap. Do not add them as independent tests or quote them as player sessions. No external player interviews, device benchmarks or independent reviews have been performed.

## 7. Build, test and recovery procedure

Use the [Godot 4.7.2 standard editor and matching export templates](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable). The template archive used here matched the release SHA-512 sum. Keep platform tools and signing credentials outside the repository.

1. Check out the reviewed commit into a clean directory. Confirm the Git tree and save a copy of any previous player checkpoint. The alpha uses schema 2. There is no schema 1 migration.
2. On Linux with Python 3 and GNU timeout available, run the following from the repository root.

```bash
godot --version
bash game-client/tools/verify.sh
git diff --check
```

3. For rendered QA use a disposable local user-data directory and an empty screenshot folder. A display and graphics driver are required. The synthetic journey copies inventory and directly triggers test-only scenarios. Keep it out of normal gameplay.

```bash
cd game-client
qa_root="$(mktemp -d)"
mkdir -p "$qa_root/images"
XDG_DATA_HOME="$qa_root/user" CAPTURE_DIR="$qa_root/images" \
  godot --resolution 1152x648 --fixed-fps 60 --quit-after 500 -- --journey-test --capture
```

4. With templates installed, import and export from the game-client directory. Set the Android SDK and Java paths locally in the editor. The test APK used Android Build Tools 36.0.0. The debug keystore is local only.

```bash
mkdir -p exports/{linux,windows,web,android}
godot --headless --import
godot --headless --export-release Linux exports/linux/ProjectEarth.x86_64
godot --headless --export-release Windows exports/windows/ProjectEarth.exe
godot --headless --export-release Web exports/web/index.html
godot --headless --export-debug Android exports/android/ProjectEarth-Android-arm64.apk
apksigner verify --verbose exports/android/ProjectEarth-Android-arm64.apk
aapt2 dump badging exports/android/ProjectEarth-Android-arm64.apk
```

5. Launch each exported build on its target hardware. Follow the [player guide](PLAYER-GUIDE.md). Verify cold start, selection, first pay, travel, sleep, background and resume, save, restart, corrupt-save fallback in an isolated test profile, final launch and free roam.
6. Include the player guide and engine notices with each ZIP. Keep all web files together, serve over HTTP and verify WebAssembly MIME type. Generate fresh hashes whenever artifacts change. A different debug signer can prevent in-place APK upgrades.
7. For a bad release, halt distribution, preserve the failing save and logs, and retain the last passing build. In an isolated profile verify the previous valid snapshot before restoring it. Never overwrite the only remaining player copy. Ship migrations only after a round trip and interrupted-write tests. If both snapshots fail, the current UI offers a new game. It cannot reconstruct missing progress.

## 8. Risk register and response to player concerns

These are anticipated risks and proposed decisions, not reports from real players.

| Severity and owner | Trigger | Current mitigation and next gate |
|---|---|---|
| P0 • Persistence | A player loses a journey or a load damages a save | Stop rollout. Preserve both files. Validate interrupted writes, full storage, downgrade and migration on every platform. Legacy and damaged saves need an explicit recovery screen. |
| P0 • Progression | A required location becomes unreachable, a paid route locks, or a reward repeats | Reproduce from fresh and mid-route saves. Fix the transition, add a replay case and retest all four islands. |
| P0 • Release engineering | Unexpected permissions, wrong package identity or exposed signing material | Stop distribution. Verify manifest, signer and hashes against release records. Keep production secrets outside builds and source. |
| P1 • Product trust | Players expect an Earth-scale world, online community or realistic traffic | Show actual gameplay and district dimensions. Label alpha scope, menu interiors and decorative traffic in every offer. Avoid announced launch dates until gates pass. |
| P1 • Android | Touch misses, phone heats up, launch fails or OS kills the app | Offer low-shadow mode. Test physical ARM64 phones with different aspect ratios, notches, back navigation, backgrounding, low storage and 30-minute sessions. Record thermals, memory and frame times. |
| P1 • Economy | Players find a repeatable money exploit or a debt trap | Keep the free clinic, charger and flights. Track cash, bank, inventory and transformed costs through a replay. Avoid any real-money economy based on editable offline saves. |
| P1 • Player experience | Repetitive streets, confusing pins, long grind or motion discomfort | Test unassisted first delivery. Watch where players stop. Add route alternatives, signs, camera comfort controls and adjustable text size based on evidence. |
| P1 • Accessibility | A player cannot use the map, operate the stick or distinguish states | Provide text and shape cues, sound toggle and relaxed needs. Test color vision, keyboard-only input, touch reach and text scaling. Screen-reader and controller support remain open. |
| P1 • Online systems | Future online play creates griefing, impersonation, privacy or moderation risk | Stay offline for this alpha. Require authenticated participants, server-side state, reconnect tests, reporting, mute/block and data-handling review before opening co-op. |
| P1 • Mods | A shared package damages saves or adds unsafe behavior | No untrusted mod loader. Design data-only packages, compatibility checks, recovery launch and provenance review before Workshop integration. |
| P2 • Support | A tester cannot reproduce a failure | Record the exact build, device, island, time, last action, save status and redacted reproduction steps. Triage on severity, not public reaction volume. |

## 9. Next production gates

| Gate | Accountable function | Evidence required to pass |
|---|---|---|
| A • Device playtest | QA and release engineering | Full journey on two physical Android device classes, one Windows PC, one hardware-accelerated Linux PC and two browsers. Include suspend, resume, audio, touch and cold reload. Clear the Android icon warning and verify updates without save loss. |
| B • Player fit | Design and research | Observe at least five consenting first-time players. Proposed gate is four of five completing the first shift without help. Record confusion, accessibility barriers and reasons to return. No silent tracking. |
| C • World depth | Gameplay, art and audio | Distinct road plans, usable interiors, consistent collision, deeper NPC routines and more varied regional jobs. Measure the original 60 FPS desktop target and a proposed 30 FPS phone floor on named devices. |
| D • Large world | Engine and tools | Stream adjacent regions, test boundary crossings and world revisions, verify stable memory after repeated travel and review save migrations. |
| E • Shared services | Online engineering and operations | Demonstrate a separate 2–4 player pilot with recovery, consistency, moderation, privacy review and an operating budget. Keep offline play functional if services fail. |
| F • Launch | Production and business | No unresolved P0 issues, documented P1 decisions, independently tested build candidates, publisher-controlled signing, accurate screenshots, license review, support contact, tested rollback and explicit authorization for publication. |

The current decision is to retain the alpha for testing and keep all six gates open. A future claim about platform readiness, player satisfaction, costs or scale should link to the relevant evidence.
