# Project Earth • Android release production record

**LumineerCo | Noida 0.4.1 alpha | 15 December 2026 | Base c7a96c0 plus the Noida 0.4.0 update**

[Android player guide](PLAYER-GUIDE.md) · [Fixes and QA](BUGS-AND-SOLUTIONS.md) · [Release notes](docs/ANDROID-RELEASE.md) · [Asset credits](ART-CREDITS.md)

## World upgrade · P01 · 21 December 2026

**Decision — isolated ARM64 test build.** Keep the published Noida installation in place. This branch uses a separate Android package. It has no access to the previous app’s private files.

[Recovery design and tests](qa/p01/README.md) · [Android signing and APK verification](qa/p01/SIGNING.md) · [Player instructions](PLAYER-GUIDE.md)

| Step | Work | Observed result |
|---|---|---|
| 87 | Inventory the frozen version 4 files | Five checkpoints per campaign opened, migrated and reopened. Migration preserved the original backup bytes. |
| 88 | Identify worlds and player facts | Home ownership, bench repair credit and story events use stable IDs outside map coordinates. |
| 89 | Add the version 5 reader | Version 2 and 3 island migrations remain covered. Newer saves and newer map revisions lock the affected slot. |
| 90 | Interrupt the save writer | All 16 restart cases recovered a whole state. Short writes, blocked staging paths, a wrong-world primary, invalid drafts and stale restore previews were covered. |
| 91 | Add the Backups screen | The Linux rendered UI test passed 91 assertions at 960 × 540. It uses a supplied file path for dialog callbacks. |
| 92 | Rehearse an Android update | A disposable Android 9 x86_64 emulator package retained both saves across a same-key update. Android refused the other signer. See the signing record. |
| 93 | Verify the branch | 117 resources, 1,575 gameplay assertions, five merchant tests and two recovery runs of 64 and 262 assertions passed. Including the private P00 files increases the second recovery run to 389. |
| 94 | Package P01 | Signed and verified a non-debuggable ARM64 APK, version 0.5.0-p01, code 6. No player data, private keys or probe scripts are included. |

The emulator tested the save systems in two dedicated Godot probe packages. The initial seed attempt failed to read a file from Android’s asset pack. Embedding the verified synthetic fixtures in the predecessor test script resolved that issue. Those fixtures were absent from the successor. Software rendering also reported GL shader errors during the emulator trial. P02 should investigate graphics separately. The emulator result establishes save continuity only. Physical ARM64 gameplay, Android document-provider behavior, thermal performance and production-key custody remain unverified.

## World upgrade · P00 · 17 December 2026

[Playable reference and reproduction instructions](qa/p00/README.md) · [Original plan decisions](qa/p00/PLAN-CROSSWALK.md)

| Step | Work | Result |
|---|---|---|
| 82 | Check the frozen source and public APK | The game and gateway matched the release tag. Package, checksum, signer and alignment passed. |
| 83 | Repeat the original tests | Clean Godot 4.7.2 import, 114 resources, 1,515 gameplay checks and five merchant tests passed. |
| 84 | Record both campaigns | Captured ten synthetic saves, 157 route events and nine 800 × 450 frames. All ten saves reopened and round-tripped. |
| 85 | Check interrupted writes | All 24 simulated layouts selected the expected save or safely rejected unreadable data. |
| 86 | Review the handoff | Assigned review roles and decisions to 64 planning files. P01 can begin with the frozen saves. Device testing and signing continuity remain open. |

The P00 revision added only test tools and documentation.

## Published 0.4.1 reference

The Android player build is the only custom download. Documentation stays in Git. The 0.4.0 notes below record the earlier multi-platform work. The current installer uses package `co.lumineer.projectearth.noida`, version code 5 and version name `0.4.1-alpha`. Keep the earlier app installed. Its signing key was unavailable, so progress remains in that app.

| Step | Work | Evidence |
|---|---|---|
| 68 | Recover the existing code | Started from the published production commit. Applied the prior 44-file update. The previous APK matched its recorded checksum. Ran the original 1,454 journey checks and the resource and merchant suites. |
| 69 | Review campaign rules | Traced both worlds through movement, passenger handoff, booking, property, jobs, earnings, weather, phone stories, local state and backup rotation. Existing tests had accepted walking a passenger between taxi stops. |
| 70 | Reproduce before changing behaviour | Added negative cases for parked taxis, progression inconsistencies, cross-world recovery, sole staged copies, weather and duplicate dates. Observed 14 failed assertions in the first expanded run. |
| 71 | Fix recovery | Validate the world before rotating the primary. Write new data separately, verify it on disk and protect any sole staged recovery copy. Restrict stored timestamps, lists, XP and campaign flags. |
| 72 | Fix travel and controls | Reset interrupted taxi legs, clamp final EV movement to remaining charge and clear momentum on depletion. Cancel outstanding weather when the player selects a preset. Keep editor panels out of player builds. |
| 73 | Make stories resumable | Add Pause story and Resume story. Keep branch, stop and serial across saves, clear pins on pause and prevent rewards while paused. |
| 74 | Recheck | Rerun content, resource, journey and merchant checks with isolated data. Inspect rendered play in the Godot compatibility renderer. Keep actual Android hardware tests on the release checklist. |
| 75 | Package | Pin Godot editor and release template hashes, use Android build tools 36.0.0 and Java 21, restore the compiled launcher alias and sign the non-debuggable export. Verify ARM64, permissions, package identity, ZIP alignment and key assets. |
| 76 | Publish | The Android workflow runs on the production branch when its release file changes. It refuses to overwrite an existing release tag. It validates the project, signs a single APK, records its hash and certificate fingerprint in release notes and checks that there is exactly one custom asset. |
| 77 | Support | A failed build stops before publication. For a bad published build, withdraw it, preserve logs and issue a new version after QA. Never advise removing an earlier installation before saves have been protected. |

### Published APK verification

| Step | Check | Recorded result |
|---|---|---|
| 78 | Trace the release | [Validation](https://github.com/LumineerCo/Project-Earth/actions/runs/49448880413) and [Android packaging](https://github.com/LumineerCo/Project-Earth/actions/runs/49448880560) passed on [65a943e](https://github.com/LumineerCo/Project-Earth/commit/65a943ef54440f33b13ef68710f2d49c27a75a3c). The tag points to this commit. |
| 79 | Retrieve [the published alpha](https://github.com/LumineerCo/Project-Earth/releases/tag/v0.4.1-alpha) | One uploaded asset, [ProjectEarth-Noida-0.4.1-arm64.apk](https://github.com/LumineerCo/Project-Earth/releases/download/v0.4.1-alpha/ProjectEarth-Noida-0.4.1-arm64.apk), exactly 67,616,268 bytes. The downloaded file agrees with the GitHub asset digest, the build log, the release notes and [SHA256SUMS](docs/SHA256SUMS). |
| 80 | Check the binary independently | Android v2 and v3 signatures and 16 KiB ZIP alignment passed. The two ARM64 native libraries have 16 KiB aligned load segments. Android resource inspection returned minimum API 24, target API 36 and only the Internet permission. ZIP integrity and the embedded Noida data matched the tagged source. |
| 81 | Update the player documentation | Link the published APK, player guide and open testing limits. Keep the tagged build unchanged. Preserve the old application and its local saves. |

**SHA-256 of the published APK**

`433df3cce22df5b3a4a03b37487e9c49474df9178739ec538d9f1ce654c424ce`

**SHA-256 of the signing certificate**

`ef8c08e2f87e2d27883585c3d27d91effcfb756802d90f69270e8e3e36c70eb4`

To check the APK from a Linux or Termux shell, run the following from the folder containing the downloaded APK.

```bash
sha256sum ProjectEarth-Noida-0.4.1-arm64.apk
```

Compare all 64 characters with the published APK digest above. If they differ, discard that copy and download it again from the release page.

### Build from source

Use Godot 4.7.2 with the matching Android release template installed, a JDK 21, Android SDK platform tools and build tools 36.0.0. Set **JAVA_HOME** and **ANDROID_HOME** to the corresponding directories. The Godot executable must be on the path or supplied in **GODOT**. From the checkout root on Linux run the following.

```bash
bash game-client/tools/verify.sh
bash game-client/tools/build_android_alpha.sh "$PWD/out/ProjectEarth-Noida-0.4.1-arm64.apk"
```

The script requires an unused output path. The alpha workflow generates a one-time PKCS12 signing key in a private temporary directory and removes it on exit. **This prevents a guaranteed in-place update with a later build.** A separately managed build can supply PE_KEYSTORE and PE_KEY_PASSWORD outside the repository. Use a dedicated persistent release signer and a migration plan before any long-term distribution. Never commit credentials. Build timestamps and signatures make independent rebuilds differ in their byte hashes.

The tag’s release page records the public APK checksum. Versioned SHA256SUMS files under docs refer to earlier distributions. The in-game UPI previews are inactive. The offline save is local and the optional weather request is player-initiated. A stable release still needs real handset testing, accessibility review and operations sign-off.

## 0.4.0 production history

## Release 0.4.0 • Noida

![The starting street beside Noida Electronic City](docs/noida/morning.jpg)

**Release decision.** Suitable for supervised, non-commercial playtesting. A player can finish seven Noida milestones and continue in free roam. The older ferry campaign remains separately playable. This is a single-player district and four fictional islands. It is not an Earth-scale release. Full photorealism, exact individual likeness, populated interiors across the city and real transport operations remain outside this build.

### Production sequence

| Step | Owner | Work and verification |
|---|---|---|
| 50 | Product | Compared the production branch with the design goals for the district, characters, gameplay and operations. Prioritised the Noida Electronic City starting area. |
| 51 | Engineering | Imported 0.3.0 with Godot 4.7.2, ran the baseline journey and recorded 1,038 checks. Preserved the four islands, existing controls, save migration and disabled checkout. |
| 52 | R&D | Evaluated the specified origin, projection and district extent against an OpenStreetMap extract. Selected 1,770 × 1,410 m, approximately 2.496 km². Exported numeric geometry and attribution only. Removed source editor identities and free-form tags. |
| 53 | Environment | Projected coordinates to UTM 43N, clipped and simplified paths, triangulated roofs, extruded walls at 3.2 m per floor and added façade glass, rough asphalt, lane paint and rainy surfaces. Batched mesh sections by 100 m cells. Indexed collision polygons in 32 m cells. |
| 54 | Art | Built a separate station set, platform supports, three-car train, auto-rickshaw, market counters, signs, streetlights and trees. Aligned the set approximately to the station corridor. Rendered the four mapped rail fragments on the map. Rail animation is limited to a local straight track. |
| 55 | Characters | Fitted two clothed MakeHuman-based meshes, Aman and Kavya. Added 78-joint rigs with breathing, eyelid, eye, jaw, wrist and finger movement as well as stride, turning and fatigue. Applied to default Noida players, Asha and selected neighbours. Other residents and the trail outfit use earlier rigs. Confirmed joint counts in the running scene. |
| 56 | Simulation | Added a local India-time start, one-timescale active clock, 15-day months, 180-day years and 45-day seasons. Menus pause time. Travel, sleep and observations add explicit time. Heat changes sprint cost, rain affects EV speed and road appearance, winter mist limits visibility. Added step sounds and ramped acceleration. |
| 57 | Weather | Added a manual refresh for fixed coordinates with timeout, response size and type checks, no redirects, a minute between refreshes and a 30-minute memory-only result. Used synthetic valid and malformed observations. No live forecast is required for progression. |
| 58 | NPC design | Added eight local identities, schedules, work goals, daily balances and expenses, month-end obligations, mood and a five-day encounter history. Characters assigned to active stories use a distinct meeting point. Ordinary NPCs receive full animation near the player, roughly 15 and 5 updates per second at 8 and 20 m, then hide at 45 m. This saves animation work. Mesh simplification and full behaviour AI remain open. |
| 59 | Writing | Connected the courier route, workshop pattern, housing, birdwatching, a phone story, the tech hub and station handover. Authored six additional three-stop stories with two branches each. The seed selects resident, finish, card order and bonus. Both routes use the same offline story engine. |
| 60 | Systems | Implemented $5 local rides, a free trip back to work and a taxi restriction. Digit sequence resets on a wrong press and pays once. Added an owned room with bed, work desk, kitchen upgrade and furniture collisions. Persisted the exterior door as the safe reload point. |
| 61 | Economy | Used game credits for jobs, property and purchases. Added limited aid for players out of funds. Record the outstanding balance, remaining restricted support and net earnings. A meal, lodging or local ride can use support. Recover at most half of eligible income up to spent aid. Offer one daily net $54 chai order after café ownership. No yield promise, bank access or cash conversion. |
| 62 | Interface | Added a two-world start menu, GPS-free street map, full-area overview, local ride picker, city journal, neighbour list, workshop, controls for weather, compact HUD and graphics. The default preset is Balanced. Eco forces shadows off. |
| 63 | Persistence | Migrated old island profiles from schema 2 and 3 to 4. Guarded slot 0 for islands and 1 for Noida, including staged and fallback reads. Checked calendar, city bounds, progress dependencies, contact arrays, aid balance, time scale and inventory. |
| 64 | QA | Tested route access, circuit replay, finances, story routes, camera, interior movement, rain, menu bounds, malformed saves and two-way world switching. Inspected captured frames and corrected the pillar clearance, misplaced roadside props and test scene lifetime issues. Details are in the defect register. |
| 65 | Build | Used the build commands below. The Android package remains co.lumineer.projectearth.stories with version code 4. Kept the 0.3 debug certificate, repaired launcher resource aliases, aligned and verified v2/v3 signing. Confirmed ARM64 and the offline district inside the APK. Internet permission supports the opt-in weather request. |
| 66 | Platform QA | Ran staged files through clean import and verification. Captured a rendered Noida journey. Launched the Linux and local WebKitGTK exports with pointer input through character creation, the Metro desk and Courier selection. Confirmed the saved Linux job. Inspected the Windows PE and package files. A WebKit framebuffer diagnostic led to a web-only canvas setting and a fresh smoke run. |
| 67 | Delivery | Packaged the player guide, asset credits and Godot notices with the desktop and web exports. Tested archive integrity, preserved [0.3.0 hashes](docs/SHA256SUMS-0.3.0) and recorded the distributed files’ [SHA-256 hashes](docs/SHA256SUMS-0.4.0). Reviewed the Git tree against the staged files. |

### Reproduce the map

The game loads the checked-in [map](game-client/sector/noida.json) locally. No map server, player coordinates or location permissions are needed. Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The derived database can be downloaded and reused under that license. To regenerate with a suitable local OSM XML extract, install pyproj and Shapely in a separate Python environment and run `python3 game-client/tools/build_sector.py path/to/sector.osm`. Use WGS84 west 77.372, south 28.621, east 77.391, north 28.635. Keep raw XML outside the repository. If source data changes, repeat path tests, review counts and update checks only after inspection.

| Field | Decision |
|---|---|
| Projection | EPSG 32643. Origin 28.6280 N, 77.3811 E. East positive X and south positive Z. Clip X −885…885 and Z −690…720 metres. |
| Content | 613 building polygons, 349 highway sections including paths, four rail fragments, four green polygons. Of 613 heights, 28 used tagged floors and 585 used a game default. Widths are class estimates. |
| Input limitations | Exteriors of closed ways only. Courtyard holes, complex relations, real storefront names, road grade and elevation surveys are absent. Some open land may correspond to unmapped or omitted buildings. The environment is for play only. |
| Reproducible data | SHA-256 `5c9019fd09de7ac284871cff47b58be4eeef2f95da5dfe1f63cac92e5105ef64`. The map is a snapshot. There is no background download. |
| Weather | [Open-Meteo](https://open-meteo.com/) sample only on request. The free endpoint is for non-commercial evaluation. Check [usage terms](https://open-meteo.com/en/terms) or use offline simulation before monetization. |

### Scope decisions, player concerns and next gates

| Concern from design or testing | Current safeguard | Release gate and owner |
|---|---|---|
| Players expect a faithful city and lifelike people | Describe the mapped area and invented sets. Provide in-engine screenshots. | Art to collect permitted reference material, validate landmarks in person, add body variation, improve skin and cloth, ground the feet on slopes and reduce crowd repetition. |
| Phone heat, stutter or nausea | Reduced character updates, graphics controls, adjustable orbit, recenter and compact display. No persistent camera shake. | QA to run 30 minutes on a 4 GB Android handset, measure frame times, memory, heat, battery and resume. Goals are 30 fps, process under 1.8 GB and base download under 250 MB. Only file size was measured. |
| Local stories become repetitive or mask the main route | Each world has six templates. Offer manual start, skip, auto-next toggle and City life progress. | Design to measure comprehension of the first shift, time to the first home, early exits and repeated story paths with consenting testers. Add Hindi localization and accessibility testing. |
| Misleading realism in money or identity | Keep virtual credits separate. Leave real UPI, merchant settlements, trading for cash and payouts disabled. Never store a selfie. Two name changes per local profile. | Operations to review merchant ownership, customer support, refunds, dispute recovery, platform rules, privacy and applicable professional advice before any real sales. No real payment tests. |
| Real names, location and external service requests | Resident names and stories are fictional. Only explicit weather refresh uses the public endpoint. The service can see the requester’s IP. | Privacy QA to inspect network requests on device, file picker permissions, cancellation and browser storage. Provide an offline-only build for sensitive deployments. |
| A single neighbourhood cannot represent a planet | Keep the current map modest and local. Check extraction and route connectivity per region. | Engineering to prototype streaming and spatial origin changes, per-tile budgets, licensed additional regions, accessible interiors and reliable transit before expanding. Co-op and cloud recovery require separate architecture. |

### Build and rollback

Follow the commands under **Build, verify and recover** below with a new output directory. After the Web export, from game-client run `python3 tools/finalize_web.py ../out/web/index.html` to avoid retaining the WebGL drawing buffer. Change the final APK filename to `ProjectEarth-Noida-Android-arm64.apk`. Run the clean test suite from the repository root. For focused rendered QA set CAPTURE_DIR to an existing directory and launch `godot --path game-client --fixed-fps 60 -- --journey-test --sector-only --capture` in an editor build. This uses a temporary QA save directory. Use a dedicated OS profile for manual tests. Preserve the installed Stories app when upgrading. Back up profiles before replacing a build. A previous binary may reject schema 4. Restore the matching old save and binary together during rollback, and never share the private test key.

## Earlier production record • Stories

The following notes describe the historical versions and their original test evidence. The 0.4.0 decisions above supersede the older single-save, platform and feature descriptions.

## Release 0.3.0 • Stories

![Live character selection](docs/stories/female.jpg)

**Scope** — four playable island districts, an offline story campaign, repeatable side stories, editable players, NPC encounters, earnable clothing, pets, property upgrades and two vehicles. The requested “3.5D” direction is implemented through real-time perspective, animated rigs, material variation, lighting and portrait framing. The visual target is more natural 3D. Production still needs art, animation and hardware work to approach photorealism. This release has no live billing or online account service.

### Production steps

| Step | Responsibility | Execution and evidence |
|---|---|---|
| 33 | Research | Reviewed 450bbe3 and ran the existing 397-assertion journey. Traced input, stat regeneration, transfers, price rounding, ownership, save rotation, modal menus and actor rigs. Recorded the gaps in the [defect register](BUGS-AND-SOLUTIONS.md). |
| 34 | Product | Kept the ferry campaign and all side stories free. Reserved rupee pricing for optional cosmetic finishes. Defined one local profile with a free initial name and two saved name changes. Avoided pay-to-win bonuses, consumable purchases and random paid outcomes. |
| 35 | Privacy | Chose preset matching over storing photographs. Reviewed [Godot native file-dialog behavior](https://docs.godotengine.org/en/stable/classes/class_filedialog.html). Added local PNG/JPEG header, size and pixel checks, browser file selection, sampling, manual overrides and cancellation. No face recognition or gender inference. |
| 36 | Character art | Produced two clothed MakeHuman variants with the existing mesh pipeline. Fitted jacket, tee, jeans, hair, brows, eyes and shoes. Shared skeletal naming and isolated the clothing, hair and skin materials of each actor. Added a rotating studio, portrait lens and lamps. |
| 37 | Visual QA | Rendered the studio, adjusted light intensity and camera distance, changed arm rest angles and fixed preview mesh cleanup. Added a distinct Dispatch appearance, sun movement, breathing, head motion and proximity turns. Checked full and close views. |
| 38 | Narrative | Authored six local scenarios with two choices each. Derive cast, final stop and bonus from seed, island and sequence. Save route state. Give shifts priority. Verify actual location, one-time pay and optional auto-next. Check 288 route combinations including repeats. |
| 39 | Simulation | Assigned the relevant resident to a story stop, added personal dialogue, daily visit memory and an every-third-visit gift. Added an animated fox and fawn, a follow distance, obstacle checks and stowing while driving. |
| 40 | Vehicles and homes | Created Voyager with an estate roof, rails, lights and four wheels. Shared paint and battery with the compact. Added flat planters, ownership checks and shop access from the garage, home, trail, phone and pause menu. |
| 41 | Interface | Grouped common operations in Phone and Pause. Added camera speed, hints, simpler settings, free name tracking, item details, preview-only paid items and feedback after actions. Reviewed touch target bounds in menus. |
| 42 | Reliability | Unified frame timing and sprint state. Fixed bank overflow, nonpositive stock checks, resale quotes, multi-level XP, stale input and development-console exposure. Inspected edge cases and added regressions. |
| 43 | Save engineering | Added version 3 profile defaults, version 2 migration and normalization. Validate progress, equipment, currencies, inventory, stats, catalog, journal and paid claims. Recovered both a staged file and an earlier backup in isolated fixtures. |
| 44 | Payment research | Reviewed [UPI verification](https://developers.google.com/pay/india/api/web/handle-response) and [distribution policy](https://support.google.com/googleplay/android-developer/answer/9858738). Implemented an MIT-licensed intent adapter, manual reconciliation terminal, SQLite ledger, signed receipts and refund recording. Disabled collection pending merchant readiness. |
| 45 | Financial QA | Generated a temporary RSA test key. Checked correct credit, rejected evidence, duplicate and concurrent attempts, cross-player replay, cross-item replay and a refund marker. Discarded test keys from deliverables. No money was sent. |
| 46 | Integration | Ran the resource scanner, core, save, clock, content, campaign, merchant and new feature suites. Fixed numeric array comparisons, a method name collision and headless errors. Repeated validation until the log and exit checks passed. |
| 47 | Platform builds | Exported Linux and Windows x64, a single-threaded Web build and Android ARM64 with Godot 4.7.2. Used a separate Android package and test signer so the previous install can remain in place. Corrected the themed icon resource path, aligned, re-signed and verified the APK. |
| 48 | Playtest | Reviewed in-game captures. Exercised both exported Linux and local WebKitGTK with pointer and keyboard controls through character creation, Dispatch and the first courier objective. Read the Linux snapshot to confirm the selected model and job. The web host lacked audio output. |
| 49 | Delivery | Updated the player guide, credits, issue register, merchant runbook and test instructions. Packaged notices, checked archive integrity and generated [SHA-256 fingerprints](docs/SHA256SUMS-0.3.0). Preserved [0.2.0 fingerprints](docs/SHA256SUMS-0.2.0). |

### Build, verify and recover

Use Linux, Python 3.10+, OpenSSL CLI, Godot 4.7.2 and the matching export templates. For Android this build used JDK 21 and Android SDK build-tools 36.0.0. Set the editor's SDK paths and create a local debug keystore. Keep it outside the repository. Release signing, merchant signing and Android debug signing are separate concerns.

```bash
bash game-client/tools/verify.sh
mkdir -p out/{linux,windows,web,android}
cd game-client
godot --headless --export-release Linux ../out/linux/ProjectEarth.x86_64
godot --headless --export-release Windows ../out/windows/ProjectEarth.exe
godot --headless --export-release Web ../out/web/index.html
godot --headless --export-debug Android ../out/android/raw.apk
python3 tools/finalize_android.py ../out/android/raw.apk ../out/android/ProjectEarth-Stories-Android-arm64.apk \
  --template "$HOME/.local/share/godot/export_templates/4.7.2.stable/android_debug.apk" \
  --build-tools "$ANDROID_HOME/build-tools/36.0.0" --debug-keystore "$DEBUG_KEYSTORE"
```

The finalizer accepts the matching debug template only. It checks the precondition for the Godot themed-icon issue, restores the missing compiled alias, applies ZIP alignment, signs with the debug keystore and verifies the result. If the template differs, inspect the resources before proceeding. Never publish this debug artifact as a store release. Package desktop and web with PLAYER-GUIDE.md, ART-CREDITS.md and the engine notices. Test each archive with `unzip -tq`, calculate SHA-256 and compare with the manifest for the distributed files. Rebuilt binaries may differ by signer and timestamp.

**Final local verification** — 9 content files, 40 service points, 110 loadable resources, 14 base assertions, 1,038 journey assertions and five merchant tests passed. The Android package is co.lumineer.projectearth.stories, version code 3, min SDK 24, ARM64. The four archives passed integrity checks. Android handset, Android native photo picker, Windows runtime, browser audio and real banking flows require separate acceptance. The [open issues table](BUGS-AND-SOLUTIONS.md#open-issues-and-next-acceptance-gates) assigns the follow-up work.

**Recovery** — preserve the full local saves directory before changing versions. A v2 save is upgraded when read, then persisted as v3 on save. Migration requires access to the same data directory. A separate Android app cannot import the other app's private storage automatically. If necessary, retain the old app, restore the previous matching backup and compare progress before replacing any file. Do not send raw saves to public issue trackers.

## Earlier production records

The sections below retain the original scope, commands and limitations of previous releases. Use the instructions above for 0.3.0.

**LumineerCo | Production record 02 | 13 December 2026 | Offline 3D alpha 0.2.0**

[Player controls](PLAYER-GUIDE.md) · [Art sources](ART-CREDITS.md) · [Build fingerprints](docs/SHA256SUMS-0.2.0) · [QA commands](game-client/tests/README.md)

![The starting scene with normal controls](docs/street/play.jpg)

## Release 0.2.0 • Street-level 3D

The player asked for a real sense of depth in people, buildings, vegetation, vehicles and wildlife. The earlier build used 3D boxes and a fixed orthographic camera. That removed perspective cues and made limbs, tyres and branches look rectangular. The visual goal for this revision was recognizable forms in motion at eye level. The result is a playable real-time 3D alpha with simplified materials and animation. It does not meet a photorealism target.

### Production steps and decisions

| Step | Department | Action and verification |
|---|---|---|
| 20 | Research | Inspected camera projection, character geometry, draw batching, traversal and the HUD at revision 24a4461. Retained the district coordinates and version 2 save format. |
| 21 | Art research | Selected the MakeHuman CC0 base and system pack, Poly Haven surface scans and the Khronos animated fox. Recorded authors, licensing, processing and source links in the art credits. No paid asset service or online connection is required during play. |
| 22 | Character art | Fitted adult bodies, clothing, hair, shoes, eyes and brows. Combined weights into 13 joints, checked limb names and exported three clothed glTF characters. The body meshes and outfits share one skeleton topology. |
| 23 | Animation | Connected arm and leg movement to distance traveled. Added knee and foot movement, jumping poses, body sway and turns. Residents use the same rig. Check for wrist, knee and clothing clipping at extreme camera angles. |
| 24 | Vehicles and vessels | Built a curved sedan with separate wheels, glass, rims, lights and paint. Modeled a ferry and sailing boats with curved hulls, sails and rails. Verified a player vehicle in the camera gallery and added collision for the parked sedan. |
| 25 | Wildlife | Added animated foxes, a walking deer and birds with moving wings. Tested placement at Nature trail. Moved benches away from the walking circuit after a capture showed an overlap. Animals follow preset routes. The journal has 20 names and uses a shared bird mesh with regional size and tint variations. |
| 26 | Environment | Built branches and leaf clusters, broadleaf and conifer models, brick and plaster façades, framed windows, balconies, shopfront signs, street lamps, textured roads, a round lighthouse and a wooden pier. Added a sky panorama, distant ridges, sun shadows, night lamps, weather and moving water. |
| 27 | Camera | Changed to third-person perspective. Added orbit, pinch, mouse zoom, wall and trunk distance checks, a camera-relative compass and a north-up map. Moved the starting camera when a render showed the dispatcher behind the map. View hides the HUD and Center restores the follow angle. |
| 28 | Integration | Bundled 11 GLBs and 15 WebP textures directly in the game. Imported character textures from the embedded GLB data. Disabled Git LFS filters specifically for these compact GLBs so a normal checkout has the actual files. |
| 29 | Quality assurance | Corrected an untyped map heading found at launch. Added regression checks for perspective, rig and wildlife presence, separate stick and look touches, pinch release, HUD recovery and recentering. Replayed the original campaign, economy and corruption cases. |
| 30 | Packaging | Increased the Android version code to 2 and exported all four targets. The previous ephemeral test signer was unavailable. Used a new local test signer and a separate application ID to avoid forcing an uninstall. Kept signing material outside Git. |
| 31 | Playtest | Exercised the exported Linux executable and the HTTP-served WebKitGTK build with keyboard and pointer input. Checked active-job persistence and looked at captured scenes. Verified each package, generated SHA-256 sums and recorded platform gaps below. |
| 32 | Review materials | Captured an 8.4-second silent preview from the game at 960 × 540. A separate capture script selected camera angles, moved the character and vehicle, and cut between locations. Encoded 168 frames at 20 frames per second. The preview is an offline render and gives no device-performance guarantee. |

### Runtime ownership

- [IslandWorld](game-client/scripts/world/IslandWorld.gd) manages the camera, lighting, agents, travel position and collision checks.
- [Streets](game-client/scripts/world/Streets.gd) creates the district, structures, landscape and street props. [Marine](game-client/scripts/world/Marine.gdshader) shades and animates water.
- [StreetActors](game-client/scripts/world/StreetActors.gd) instantiates the shared models and animates joints and wheels. The [art directory](game-client/art) contains the runtime source models and texture files.
- [Game](game-client/scripts/core/Game.gd) handles movement and independent look, pinch and stick inputs. [IslandHUD](game-client/scripts/ui/IslandHUD.gd) draws the compass, map, controls and credits. [Journey](game-client/tests/Journey.gd) verifies behavior.

### Release evidence

| Check | Observed result |
|---|---|
| Static and original checks | Nine JSON files, 40 service points, 107 scripts, scenes and resources, 14 original tests. All passed. |
| Automated play | 397 headless assertions passed. The rendered run passed 407 including ten frame captures. These counts cover the same scenario and must not be added. |
| Gallery | Eight 1440 × 810 frames taken in a separate scripted scene review. Locations and angles were selected in the game. The review images omit the controls in View mode. |
| Linux x64 | The exported game launched under Xorg with software graphics. Started Courier, moved, hid the HUD, dragged the camera, paused and saved. The save contained the active parcel job. Software rendering gave a VSync warning. No hardware frame-rate claim. |
| Web | Validated WebAssembly. WebKitGTK loaded the web export, opened Dispatch, accepted Courier, moved, changed camera angle, saved, reloaded and continued at the Old Town Market objective. The camera resets on load. Audio output was unavailable on the test host. |
| Android ARM64 | Verified package co.lumineer.projectearth.street, launcher name Project Earth 3D, SDK target 36, ARM64 and APK v2/v3 signatures. No physical device test. The themed-icon reference warning from the base template remains. |
| Windows x64 | Verified the PE32+ executable, embedded GDPC marker and ZIP integrity. Windows execution and publisher signing remain open. |
| Delivery | APK and three ZIPs passed archive and SHA-256 checks. The player guide, engine notices and art credits accompany the three ZIPs. Credits are available from inside the APK. |

### Remaining visual and release risks

- **Phone performance.** More triangles, transparency and textures increase load. Switch off sun shadows under Settings on constrained devices. Measure thermal behavior, frame times, memory, touch latency and startup on physical phones before claiming support.
- **Clipping and repetition.** Buildings still share a grid and modular parts. Store interiors remain menus. Pedestrians, traffic and wildlife are ambient. Body parts, vehicles and vegetation can overlap. The camera contracts near walls and hides the player or car when too close. Test narrow corners and low camera angles before extending the collision model.
- **Visual expectations.** Show normal HUD screenshots alongside gallery images. The small cast and single car model are reused. Weather, water, reflections, movement and distant terrain are approximate. The gallery sets positions in a test save and does not measure frame rate.
- **Capture tooling.** A standalone Godot capture script reported two unreleased GL textures at process exit after saving the preview. A four-frame repeat showed the same two warnings. The normal campaign and gallery runs closed without those errors. Test repeated scene changes under GPU monitoring before inferring anything about long-session memory.
- **Progress.** Android 0.2.0 can coexist with 0.1.0. It has a fresh save and no automatic transfer. Retain the old app to preserve its progress. On other targets keep a backup before testing. Keep the previous binaries and the old fingerprints for rollback.

**Decision** — Continue offline testing. Hardware validation, independent player testing and public launch remain open. The original production record follows for comparison. Its feature and test counts apply to 0.1.0.

---

## Previous release • 0.1.0

**LumineerCo | Production record 01 | 12 December 2026 | Offline alpha 0.1.0**

**Release decision** — Suitable for an opt-in offline playtest. Hold the public store release. The Linux build passed native input and saving. The web build resumed a saved job in WebKitGTK. Physical Android, Windows and broader browser acceptance remain open.

[Start playing](PLAYER-GUIDE.md) · [Build fingerprints](docs/SHA256SUMS-0.1.0) · [Test instructions](game-client/tests/README.md) · [Original stage index](Plan%20Docs/Stages.md)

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
| Delivery | Four packages passed archive integrity checks. | Check [the four SHA-256 values](docs/SHA256SUMS-0.1.0) before distributing copies. |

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

## 10. Plan-by-plan delivery checklist

Each link opens an original plan. The present column covers the active alpha only. The final column defines proposed work and evidence for a later build. Items there are still open. This checklist covers the two overview files and 62 stage files on disk, including the extra design notes omitted from the original stage index.

Use gates A and B first. Keep the current spending limit at ₹0 for tools and services. Physical devices, volunteered time, bandwidth and any future operating costs still need to be accounted for. Reuse available hardware for device tests. If a test requires unavailable equipment, keep the gap visible and withhold the associated compatibility claim.

### Overview

| Original plan | Present in 0.1.0 | Next check or decision |
|---|---|---|
| [Plan](Plan%20Docs/Plan.md) | The city, life and expansion milestones overlap in this release. | Prioritize bikes, fishing, pets, fitness, photography and building based on feedback after testing the basic loop. |
| [Stages](Plan%20Docs/Stages.md) | The index lists broad phases. Numbering differs from the actual files. | Production should update the index from the on-disk plans before assigning milestones. |

### World and design

| Original plan | Present in 0.1.0 | Next check or decision |
|---|---|---|
| [1.1 — Project Vision (Foundation)](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.1%20%E2%80%94%20Project%20Vision%20%28Foundation%29.md) | The player works, explores and restores a ferry. | Ask new players to explain their goal unaided and demonstrate a second activity after the finale. |
| [1.2 – Planet & World Design](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.2%20%E2%80%93%20Planet%20%26%20World%20Design.md) | Four fictional islands represent the initial region. | Define the planet map, coordinate units and reachable borders. Verify map scale against travel times. |
| [1.3 – World Map Design (Master Plan)](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.3%20%E2%80%93%20World%20Map%20Design%20%28Master%20Plan%29.md) | Local maps show ten named destinations per island. | Add a regional overview. Confirm pins survive a round trip without pointing at another island. |
| [1.4 – Continent Layout & Planet Geography](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.4%20%E2%80%93%20Continent%20Layout%20%26%20Planet%20Geography.md) | Coastlines, a peak and fields give visual context. | Author a continent prototype and audit terrain seams, water levels and sight lines. |
| [1.5 – Country & Political Design](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.5%20%E2%80%93%20Country%20%26%20Political%20Design.md) | All islands use one fictional currency and common rules. | Review fictional jurisdictions, stereotypes and border labels with diverse readers before adding politics. |
| [1.6 – World Scale, Streaming & Technical Planning](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.6%20%E2%80%93%20World%20Scale%2C%20Streaming%20%26%20Technical%20Planning.md) | Travel replaces the active island. | Measure memory and frame times across 50 crossings before introducing adjacent streamed areas. |
| [1.7 – Technology Stack & Project Architecture](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.7%20%E2%80%93%20Technology%20Stack%20%26%20Project%20Architecture.md) | Godot 4.7.2 runs the offline client. | Document data ownership at module boundaries and demonstrate clean builds on the supported operating systems. |
| [1.8 – Asset Pipeline & Content Creation](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.8%20%E2%80%93%20Asset%20Pipeline%20%26%20Content%20Creation.md) | The client constructs its own art and cue at runtime. | Record author, source, license, size and import settings for every new asset before it enters a build. |
| [1.9 – Gameplay Systems Master Plan](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.9%20%E2%80%93%20Gameplay%20Systems%20Master%20Plan.md) | A shift pays for food, transport or longer-term goals. | Balance the first hour using actual play logs volunteered by testers. Check routes with zero credits. |
| [1.10 – Complete Production Bible](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.10%20%E2%80%93%20Complete%20Production%20Bible.md) | Sections 1–9 record this build’s scope and decisions. | Reconcile proposed budgets and target scale against device and playtest evidence at each release. |
| [1.11 — NPC Brain & Memory System](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.11%20%E2%80%94%20NPC%20Brain%20%26%20Memory%20System.md) | A repeated greeting on the same day earns no extra XP. | Test persistent recall, forgetting and bounded memory use across many residents and days. |
| [1.12 — Shared World Architecture](Plan%20Docs/Stage%201%20-%20Planning/Stage%201.12%20%E2%80%94%20Shared%20World%20Architecture.md) | The save and clock belong to a single player. | Define which shared actions a server owns. Demonstrate consistent recovery for two players after a disconnect. |

### Engine and build

| Original plan | Present in 0.1.0 | Next check or decision |
|---|---|---|
| [2 — Development Phase](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202%20%E2%80%94%20Development%20Phase.md) | Source, tests and four playable packages exist. | Repeat import, build and recovery on a second clean machine. |
| [2.2 Repository & Version Control](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.2%20Repository%20%26%20Version%20Control.md) | Changes are isolated on the production branch. | Review the diff and passing CI at an exact revision before considering a merge. |
| [2.3 Game Project Setup](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.3%20Game%20Project%20Setup.md) | Boot reaches the waterfront menu. | Test cold launch and missing user data on each supported platform. |
| [2.4 Engine Configuration](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.4%20Engine%20Configuration.md) | The compatibility renderer supports the tested Linux and web paths. | Check phone safe areas and renderer behavior across real GPU families. |
| [2.5 Folder Architecture](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.5%20Folder%20Architecture.md) | Runtime and experimental files share a repository. | Trace dependencies from Boot and quarantine unused modules before removing old paths. |
| [2.6 Plugin Management](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.6%20Plugin%20Management.md) | The active campaign requires no external plugin service. | Record purpose, pinned version, license, removal test and maintainer for future dependencies. |
| [2.7 Asset Database](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.7%20Asset%20Database.md) | Island JSON and item resources supply the live content. | Reject duplicate identifiers and missing references across the full future asset catalog. |
| [2.8 Debug Framework](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.8%20Debug%20Framework.md) | Logs, automated scenarios and frame captures expose defects. | Test diagnostics on low-memory devices. Review logs for personal data before accepting reports. |
| [2.9 Build System](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.9%20Build%20System.md) | Source verification runs in Actions. Four packaging presets were used locally. | Reproduce each package on a clean runner and check manifest, notices and signatures independently. |
| [2.10 Documentation System](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.10%20Documentation%20System.md) | The guide, this record and QA instructions describe the live path. | Have a second developer perform a clean setup using the committed instructions. |
| [2.11 Development Automation](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.11%20Development%20Automation.md) | The verifier stops on script errors and missing completion markers. | Test a deliberately broken resource in a disposable branch and confirm CI blocks that change. |
| [2.12 First Prototype](Plan%20Docs/Stage%202%20-%20Prototype/Stage%202.12%20First%20Prototype.md) | A player can start, accept a job, move and resume. | Pass the unassisted first-paycheck test in gate B. |

### First city

| Original plan | Present in 0.1.0 | Next check or decision |
|---|---|---|
| [3 — First City Phase](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203%20%E2%80%94%20First%20City%20Phase.md) | Nova City links streets, buildings and services. | Test one continuous session covering all ten services with no trapped player or obstructed prompt. |
| [3.2 — Road Network & Layout](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.2%20%E2%80%94%20Road%20Network%20%26%20Layout.md) | A road grid, curbs and crossings connect lots. | Validate turns, crossings and sidewalk continuity on an irregular road network. |
| [3.3 — Buildings & Modular Assets](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.3%20%E2%80%94%20Buildings%20%26%20Modular%20Assets.md) | Shared modular geometry builds visible façades. Services open menus. | Build one walkable interior and prove entry, exit, camera and save restoration. |
| [3.4 — NPC Spawning & Wandering AI](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.4%20%E2%80%94%20NPC%20Spawning%20%26%20Wandering%20AI.md) | Eight residents move on simple schedules alongside the dispatcher. | Stress-test spawning, animation changes and pedestrian crowding during work transitions. |
| [3.5 — Shops & Economy Integration](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.5%20%E2%80%94%20Shops%20%26%20Economy%20Integration.md) | The market supports stock checks, buying and selling. | Replay a full day of purchases and rejected refunds. Audit local pricing before splitting island markets. |
| [3.6 — Traffic System & Vehicles](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.6%20%E2%80%94%20Traffic%20System%20%26%20Vehicles.md) | Ambient vehicles loop through streets and an EV is controllable. | Add intersection priority and test player obstruction, traffic queues and recovery from gridlock. |
| [3.7 — City Districts & Zoning](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.7%20%E2%80%94%20City%20Districts%20%26%20Zoning.md) | Regional landmarks distinguish a shared street layout. | Test whether players recognize unlabeled residential, commercial and industrial areas. |
| [3.8 — Navigation Mesh & Pathfinding](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.8%20%E2%80%94%20Navigation%20Mesh%20%26%20Pathfinding.md) | The QA grid verifies reachable pads. The live compass points directly at the target. | Test live walking and car routes around a closed road, including rerouting and arrival. |
| [3.9 — Soundscape & City Ambience](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.9%20%E2%80%94%20Soundscape%20%26%20City%20Ambience.md) | A synthesized cue has a sound toggle. | Build street and shoreline sound zones. Verify transitions, mute, headphones and resuming audio on phones. |
| [3.10 — Day-Night Cycle & Lighting](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.10%20%E2%80%94%20Day-Night%20Cycle%20%26%20Lighting.md) | The clock changes lighting and residents’ positions. | Inspect night crossings, windows, streetlights and UI contrast at dusk and dawn. |
| [3.11 — Performance Optimization & LOD](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.11%20%E2%80%94%20Performance%20Optimization%20%26%20LOD.md) | Static lots batch repeated meshes. Shadows can be disabled. | Record memory, draw calls and frame-time percentiles on named hardware before setting detail thresholds. |
| [3.12 — First City Playable](Plan%20Docs/Stage%203%20-%20First%20City/Stage%203.12%20%E2%80%94%20First%20City%20Playable.md) | The journey test checks service access and the first payment. | Play the complete city checklist without scripted movement on a phone and a PC. |

### Life and careers

| Original plan | Present in 0.1.0 | Next check or decision |
|---|---|---|
| [4 — Gameplay Phase](Plan%20Docs/Stage%204-%20Gameplay/Stage%204%20%E2%80%94%20Gameplay%20Phase.md) | Jobs, needs, housing and story state interact. | Run a multi-day session across sleep, travel, recovery, saving and resuming with an active job. |
| [4.1 — Player Character & Stats](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.1%20%E2%80%94%20Player%20Character%20%26%20Stats.md) | Stats, stamina, experience and skills affect play. | Test boundary values and make each skill increase apparent to the player. |
| [4.2 — Money & Banking](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.2%20%E2%80%94%20Money%20%26%20Banking.md) | The ATM moves money between cash and bank. | Reconcile balances on save failure, recovery and maximum-value transfers. |
| [4.3 — Inventory System](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.3%20%E2%80%94%20Inventory%20System.md) | The bag tracks quantities and weight. Food and drinks can be consumed. | Test a completely full bag, partial stacks and item removal during future save migrations. |
| [4.4 — Phone & Communication](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.4%20%E2%80%94%20Phone%20%26%20Communication.md) | The phone offers messages, objectives and journal access. | Test long strings, small screens, navigation history and read state on restart. |
| [4.5 — Jobs & Careers](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.5%20%E2%80%94%20Jobs%20%26%20Careers.md) | Courier, survey, taxi and mechanic shifts pay for assigned stops. | Add distinct work activities and test cancellation and promotion at every stop. |
| [4.6 — Missions & Story](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.6%20%E2%80%94%20Missions%20%26%20Story.md) | The ferry story has required locations, a one-time reward and a finale. | Test every allowed island order and future branches for unreachable objectives. |
| [4.7 — Health & Survival](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.7%20%E2%80%94%20Health%20%26%20Survival.md) | Food, water, rest, relaxed needs and free recovery are available. | Verify an exhausted player with an empty wallet can return to paid work on every island. |
| [4.8 — Vehicles & Garage](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.8%20%E2%80%94%20Vehicles%20%26%20Garage.md) | One rechargeable car supports paint and storage. | Validate a second vehicle type, garage ownership and exiting beside solid walls. |
| [4.9 — Property & Housing](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.9%20%E2%80%94%20Property%20%26%20Housing.md) | The flat, kitchen and café are ownership flags with persistent benefits. | Test room layouts, furniture placement and storage after switching homes. |
| [4.10 — Advanced NPC AI](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.10%20%E2%80%94%20Advanced%20NPC%20AI.md) | Residents have routines and limited conversation history. | Test personality, relationships and reputation changes after several days away. |
| [4.11 — Combat System](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.11%20%E2%80%94%20Combat%20System.md) | The ferry campaign has no combat or police encounters. | Review audience, content expectations and nonviolent paths before deciding whether to add this system. |
| [4.12 — Save System & Polish](Plan%20Docs/Stage%204-%20Gameplay/Stage%204.12%20%E2%80%94%20Save%20System%20%26%20Polish.md) | Version 2 saves have a backup and a tested recovery path. | Test low storage, interruption during writes and upgrading real older saves in isolated profiles. |

### Expansion and release

| Original plan | Present in 0.1.0 | Next check or decision |
|---|---|---|
| [5 — Expansion Phase](Plan%20Docs/Stage%205%20-%20Expension/Stage%205%20%E2%80%94%20Expansion%20Phase.md) | Four destinations form one offline campaign. | Require a complete out-and-back journey with no lost state before expanding the world. |
| [5.1 — World Expansion Architecture](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.1%20%E2%80%94%20World%20Expansion%20Architecture.md) | Only the current district is loaded. | Test sustained travel, cancelled loads and migration from positional island IDs to stable keys. |
| [5.2 — New Cities](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.2%20%E2%80%94%20New%20Cities.md) | Harbor Bay, Summit Peak and Greenfield extend Nova City. | Give each city a distinct road plan and economy. Test route discovery with the map hidden. |
| [5.3 — Airports & Fast Travel](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.3%20%E2%80%94%20Airports%20%26%20Fast%20Travel.md) | Free flights connect terminals outside active shifts. | Check all twelve directed routes, time changes, vehicle state and returning from a failed transfer. |
| [5.4 — Countryside & Farms](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.4%20%E2%80%94%20Countryside%20%26%20Farms.md) | The player plants and harvests at Willow Farm. | Test multiple plots, saving before maturity and growth after travel and sleep. |
| [5.5 — Mountains & Wilderness](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.5%20%E2%80%94%20Mountains%20%26%20Wilderness.md) | North Relay serves as a mountain destination. | Validate slopes, hiking paths and safe return from remote terrain before adding wilderness activities. |
| [5.6 — Beaches & Coastlines](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.6%20%E2%80%94%20Beaches%20%26%20Coastlines.md) | The shore bounds travel and the ferry supports the story. | Test water entry, shore exit, recovery and boat boarding before allowing water traversal. |
| [5.7 — Wildlife & Ecosystems](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.7%20%E2%80%94%20Wildlife%20%26%20Ecosystems.md) | Twenty records use one bird model and timed observation. | Test distinguishable species, population limits and repeat sightings across midnight. |
| [5.8 — Weather & Seasons](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.8%20%E2%80%94%20Weather%20%26%20Seasons.md) | Weather affects visibility or driving. Seasons follow the clock. | Check transitions on reload, accessible cues and effects on crops before adding seasonal progression. |
| [5.9 — Multiplayer & Co-op](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.9%20%E2%80%94%20Multiplayer%20%26%20Co-op.md) | No public sessions or shared economy are enabled. | Pass gate E including two clients claiming the same reward and reconnecting mid-shift. |
| [5.10 — Mod Support & Workshop](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.10%20%E2%80%94%20Mod%20Support%20%26%20Workshop.md) | Player-supplied content is disabled. | Require a safe startup option and isolated saves. Test rejected, missing and incompatible content packs. |
| [5.11 — Endgame & Post-Launch](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.11%20%E2%80%94%20Endgame%20%26%20Post-Launch.md) | The player can keep working and collecting after the crossing. | Measure voluntary returns and test optional challenges that preserve existing progress. |
| [5.12 — Final Release & Beyond](Plan%20Docs/Stage%205%20-%20Expension/Stage%205.12%20%E2%80%94%20Final%20Release%20%26%20Beyond.md) | A test build and recovery plan exist. No store launch has occurred. | Pass gate F, rehearse a rollback and approve truthful platform-specific store copy. |
