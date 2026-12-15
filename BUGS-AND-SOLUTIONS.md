# Project Earth • Defects, fixes and Android testing

**LumineerCo | Noida 0.4.1 alpha | 15 December 2026**

[Player instructions](PLAYER-GUIDE.md) · [Production and build steps](PRODUCTION.md) · [Release notes](docs/ANDROID-RELEASE.md) · [Regression suite](game-client/tests/Journey.gd)

## What changed since 0.4.0

The original journey passed 1,454 checks. The first expansion reproduced 14 failing assertions across the cases below. Related assertions are grouped together. Extra checks added after those repairs cover interrupted rides, power depletion, delayed network responses and pausing stories.

| Finding | Reproduction and effect | Fix and regression |
|---|---|---|
| A01 · High · Taxi pay | Pick up a passenger, exit the EV, walk to the flat, recall the car and claim the fare. Earlier tests actually allowed this. | Centralise parking. Interrupting a passenger leg sends the passenger back to the terminal, including flat entry and clinic recovery. An old parked mid-trip save also resets the pickup. Test both the unpaid walk and a real trip using a grid with the full car radius. |
| A02 · High · Last recovery copy | Interrupt after rotating the primary so only the staged file exists. Trigger an invalid save. The client truncated that last file. | Validate a separate pending file before changing a candidate. Protect the staged copy when no valid primary exists. The fixture uses an invalid name and verifies that the prior save is readable. |
| A03 · High · Backup rotation | Put a valid island save in the city primary position with a valid Noida backup. Recovery was silent and the next save could replace that backup with data for the wrong world. | Apply the same world check during read, recovery reporting and rotation. The test reads the backup after the next save. Detect unreadable city and island files on the title screen. |
| A04 · Medium · Progress consistency | Present a lifetime XP total that disagrees with the current level or add an unexpected skill. | Check the cumulative level formula, the stat and skill field counts and each value. This rejects inconsistent records before modifying global state. |
| A05 · Medium · Clock and geography | Supply future café payouts, future conversations, duplicate neighbour dates, a partial negative planting time or an island visit in the Noida slot. | Validate day bounds, increasing visit dates, the planting sentinel, campaign region, ride and growing state. Validate city and island time scales separately. |
| A06 · Medium · Weather | An unused condition number was accepted. An out-of-range manual choice could make a save unreadable. A late response could also override manual weather. | Accept the supported condition codes and five menu values only. Cancel pending work on manual selection and match callbacks to the active request. The test delivers a synthetic late reply. |
| A07 · Medium · Battery | A nearly empty EV could move a complete frame before parking. Momentum then carried over on foot. | Limit each step by available charge. Clear velocity and return the passenger on exhaustion. A 0.0065-unit battery is tested against 0.10 m of travel. |
| A08 · Medium · Story priorities | A local story hid the main route until completed or skipped. | Pause the active story without discarding the current decision. Check save, load and resume on both branches. A paused local story still belongs to its island. |
| A09 · Low · Release controls | The desktop diagnostic panels could still be toggled outside the editor. Eco’s disabled shadow setting also appeared interactive. | Disable both diagnostic panels in exports. Explain the Eco limit and avoid changing the hidden preference. |
| A10 · High · Android package | The 4.7.2 exporter references a missing themed icon. The old test signer was unavailable. | Restore the compiled resource alias before alignment, then sign the release template. Use a distinct application ID. Verify the package, signer, permissions, archive integrity, map, main 3D scenes and absence of developer files. |

## Release evidence and limits

- Clean verification uses Godot 4.7.2, Python 3, OpenSSL and disposable save directories. The current reference result is 1,515 journey assertions with merchant fixtures, 114 loaded resources, 14 smaller engine checks and five Python merchant tests. Rendering adds capture checks. Counts measure specific assertions and do not certify a bug-free release.
- Both rendered campaigns finished successfully. The 960 × 540 run with capture passed 1,541 checks. The 512 × 288 run without capture passed 1,512. Both logged two GL texture errors after the final check. See A11 below.
- A non-debuggable Android ARM64 build passed APK signature v2 and v3 verification, 16 KiB ZIP alignment checks and Android resource inspection. The public artifact is built and signed in GitHub Actions. Its SHA-256 and certificate fingerprint are listed on the release page.
- Physical Android installation, performance under sustained load, sound, native image selection, soft keyboard behaviour and real weather service availability remain device checks. The local test signer is temporary. There is no account-level recovery or automatic migration between package IDs.
- Offline save hashes detect damage. Someone controlling their own device can edit local progress. The build does not settle real payments or issue monetary rewards.

### A11 · Open · Two GL textures at shutdown

**Reproduction.** After import, run the following from the game-client folder in a graphical session using a disposable user profile. Read the entire log, including the lines after JOURNEY COMPLETE.

```bash
godot --audio-driver Dummy --resolution 512x288 --fixed-fps 60 --quit-after 500 -- --journey-test
```

**Observed.** With Godot 4.7.2 in compatibility mode on Mesa llvmpipe, shutdown reported two unreleased textures of 349,524 bytes each. A title launch and the Noida-only run (406 checks, add `--sector-only` after `--journey-test`) exited cleanly.

**Isolation.** In an isolated test copy, enter Nova City, rebuild the same world seven times and sample RenderingServer after each pair of frames and the post-draw signal. All eight readings reported 114,088,703 bytes of textures, 144,791,411 bytes of video memory and 279 loaded resources. That short loop closed cleanly. It did not exercise every transition or establish the cause of the full-run warning.

**Next check.** Capture a memory trace through island transfers, avatar edits and the return to Noida on an ARM64 device. Compare repeated cycles at the same camera position. Track retained resources back to their owner before changing their lifetime. If the working set keeps growing, pause wider rollout until a corrected build passes the same sequence. The warning remains open.

## Previously logged for 0.4.0

A01–A10 above supersede any earlier advice on taxi rides, pausing side stories, signatures, updates or download formats.

## Noida release findings

Reproduced issues are distinguished from preventive controls. The latter describe risks caught in design or code review. All examples use disposable local game accounts.

| ID and severity | How to reproduce or inspect | Cause and resolution | Verification |
|---|---|---|---|
| N01 High, reproduced | Call an EV on the first terminal marker. | The initial centre was pedestrian-accessible but a support column overlapped the EV radius. Moved the terminal point to local (−586, −19). | Assert 1.25 m clearance at four vehicle stops and check all ten on foot. |
| N02 High, reproduced in QA | Load an island snapshot directly while a Noida frame is active. | The previous scene continued reading city-only fields. Route switches through the title and rebuild from the loaded campaign. The QA path now uses Continue, with the engine log included in pass criteria. | Reproduced two script errors despite a zero assertion failure count in an intermediate run. Final clean scan and journey produced neither. |
| N03 High, preventive | Start a second world or present a snapshot of the wrong type. | One global save could overwrite or misread the other. Reserve slot 0 for islands and 1 for Noida. Check the type on write and when choosing primary, staged or backup data. | A Noida write to slot 0 is refused. Finishing Noida then continuing islands restores the old ending. Legacy v2 and v3 fixtures import. |
| N04 High, preventive | Trigger final, hub or circuit completion twice or interact away from the destination. | Without a stage and place guard an award might repeat. Use the current chapter, nearest marker and one advancing transaction. Circuit errors reset the pattern. | Wrong first digit resets, correct test pays $175, repeated completion keeps the balance unchanged. Impossible chapter snapshots are rejected. |
| N05 Medium, reproduced | Approach the tech hub and inspect the lane. | Random decorative trees or posts could obstruct a carriageway. Reject trees within a road half-width plus 0.55 m. Only place sign supports on available ground. | Inspected the [hub after the change](docs/noida/hub.jpg) and tested route connectivity. Floating goal plaques remain game markers. |
| N06 Medium, preventive | Arrive broke or use a booked ride during taxi work. | Paid travel could trap a player or bypass the requirement to drive. Free Metro desk return, free care, checked fare, no charge for a duplicate stop, no hired auto on an active taxi shift. | Paid ride reduces the starting wallet to $495. Free return supports the second shift. Check cancellation, low funds and boarding manually on device. |
| N07 Medium, preventive | Use assistance and immediately collect an award. | Charging for unused credits would penalise a player and could duplicate aid. Only essentials draw down support. An outstanding debt blocks repeated requests. | Of $40, a $12 service leaves $28 restricted. A $20 reward recovers $10, leaving $30 debt including the unused $28. Aid never enters cash. |
| N08 Medium, preventive | Leave the flat, resume a save or book a ride from inside. | Room coordinates could leak into the outdoor save and put the player inside a wall. Store the exterior point and keep the indoor offset transient. Block car use and bound indoor walking. | Walked inside, tried crossing a wall, booked an auto out and restored ownership from disk. |
| N09 Medium, preventive | Force a malformed temperature, missing object, out-of-range value or unexpected weather code type. | An external request must not block the campaign. Validate typed, finite values, cap the body, reject redirects, limit frequency, expire readings and retain offline state on failure. | Passed malformed and synthetic rain fixtures. No live connection or device GPS needed for automated progression. A real-device network test remains open. |
| N10 Medium, preventive | Talk to the same person on different dates or move far from the station. | Unbounded conversation logs and full updates for distant residents would grow over time. Use five visit dates per person, capped daily catch-up and distance-based animation updates. | Seven visits leave five remembered dates. Physical-device frame rate and crowd clipping remain open. |
| N11 Medium, reproduced | Start the web export under WebKitGTK with Mesa software rendering. Inspect console output as the title and character are rendered. | Preserving the drawing buffer triggered repeated invalid blit warnings in this browser. Reducing multisampling alone did not fix it. The web finalizer requests a non-retained buffer for the game canvas, which redraws every frame. | Confirmed zero WebGL rendering errors through Courier selection in the final local WebKitGTK run. The finalizer rejects unrecognised templates and is safe to reapply. Recheck mobile browsers separately. |
| N12 Low, reproduced during import | Load the new GDScript files before starting a build. | Loop values from mixed arrays caused ambiguous inferred types. Explicitly typed the offsets and boolean. | A fresh checkout imports and scans cleanly. |
| N13 Medium, preventive | Compare the street and property chapter after an active story auto-starts. | A new offer takes navigation priority. The City life screen retains the chapter objective. Selecting Other actions permits the venue interaction. | Auto-next can be switched off and the pending offer skipped. A dedicated pause-story control would improve this further. |

## Test evidence

- Ran `bash game-client/tools/verify.sh` in a clean staged checkout under an isolated user directory. The campaign suite passed 1,454 checks with zero failures. These are assertions including visibility and layout checks, not 1,454 distinct bug reports. The resource scan loaded 114 resources. The three smaller suites reported 6, 3 and 5 passes. Five merchant tests used synthetic keys and no bank transaction.
- The route test builds a two-metre four-direction grid covering the service area, rejects points within 1.15 m of obstacles and checks midpoint clearance. It found a route from near the spawn to each service radius. Direct stop tests then exercised the actual booking commands. This does not test every possible path through the map.
- The rendered focused run passed 410 checks on Linux under software OpenGL at 1152 × 648. [In-game captures](docs/noida) show the player, station, studio, flat, street map and hub. Captures use test camera positions and game times. The test used simulated mobile controls and a fixed simulation step, so its frame rate cannot be reported as handset performance.
- In the exported Linux and web games, selected Noida, created the default male avatar, opened Metro desk and started Courier. Read the isolated Linux save and confirmed `job=parcel`. Audio hardware was absent. The Windows executable passed PE architecture inspection only.
- Verified Android ARM64, version 4, package identity, launcher alias, signing and ZIP alignment. The 0.3 and 0.4 debug signer certificates match. The APK includes the same derived map digest as the source. Android installation, OS prompts, real selfie selection, frame time and upgrade on a physical phone are unverified.

## Before inviting a larger audience

| Priority | Owner | Acceptance test |
|---|---|---|
| 1 | Android QA | Upgrade a disposable Stories install, resume its save, play through Noida on a 4 GB device, switch apps during a save, and confirm recovery after forced termination. Test airplane mode and weather refresh with no connection. |
| 2 | Design and accessibility | Test legibility at several landscape aspect ratios, cutouts and large text. Check assist controls and comfort with first-time players. Review HUD and contrast in rain and night. |
| 3 | World and art | Inspect dense intersections, curb contact, tree placement, occlusion, car turns, pet clipping and whether players recognise the route. Vehicles and trains are animated scenery without a traffic simulation. The exterior map is incomplete in places. |
| 4 | Economy and support | Test full wallet, aid exhaustion, repeated rest and shop resale on extended saves. The local digest detects corruption only. It cannot protect a competitive economy or enforce account-level name changes. Keep real purchases off. |
| 5 | Platform | Run the Windows executable on supported hardware, test mobile WebGL, persistent browser storage, sound, low-memory restart and native image picker cancellation. |

## Archived 0.3.0 report

The following findings and counts apply to the Stories build. Use the record above for the current release.

## Evidence and scope

The baseline passed 397 journey assertions. That suite did not exercise several boundary conditions. We reviewed live campaign code, added negative tests, ran the editor and a rendered journey, launched Linux and web exports under synthetic keyboard and pointer input, and inspected the APK and Windows package. Test inputs and screenshots use synthetic profiles. No player photos or bank transactions were used.

The severity below indicates the consequence if triggered. **High** covers potential progress loss, compromised entitlements or misleading financial records. **Medium** covers inconsistent outcomes and blocked interactions. **Low** covers output or presentation defects. An entry marked **preventive** addresses a risk identified by reading code. It does not allege a real player incident.

## Baseline findings and solutions

| ID | Impact and reproduction | Resolution in 0.3.0 | Evidence |
|---|---|---|---|
| PE-01 · High | With only one unit of space in the bank, receive two units. The old cap credited one while history recorded two. | Reject the complete transfer before any balance or ledger change. Blank sources and nonpositive values fail too. | The regression checks balance and history length at the limit. |
| PE-02 · Medium | Query inventory for an empty item with quantity zero or for a negative quantity. The old total comparison could return true. | Reject empty IDs and nonpositive quantities before summing slots. | Two invalid queries plus atomic removal and phantom-sale tests. |
| PE-03 · Medium | Set a price modifier, price 5, modifier 1.5 and reserve 5. The shop and player used different resale formulas and fractional reserves. | Use the same floored 70% modified unit price for the quote and settlement. Guard invalid prices and insufficient reserves. | A one-item transaction consumes exactly five credits of reserve. |
| PE-04 · Medium | Toggle Run on the stick, then compare stamina with held Shift. Regeneration watched only the keyboard action. | A common sprint flag is set by actual movement before regeneration runs. Reset on pause and new game. | Stick input suppresses recovery, stopping enables recovery. |
| PE-05 · Medium | A stalled frame reduced player movement time but advanced needs and the game clock by the full pause. | Clamp active delta to 250 ms in movement, survival and the clock. The autosave interval remains wall-time based. | A one-second synthetic stall advances 30 game seconds at scale 120. |
| PE-06 · Medium | A large single reward spanning multiple levels continued using the first threshold. Negative XP also reduced progress. | Recompute the next threshold after each level. Disallow negative XP and skill awards. | A grant that used to cross two levels now advances one with the correct remainder. |
| PE-07 · High, preventive | A structurally valid snapshot could contain level zero, impossible skill XP, negative counters, invalid maximum health or weight. | Validate ranges, level-specific caps, capacities and actual inventory weight before replacing runtime state. | Mutation tests cover level, skills, health, XP, counters and capacity. |
| PE-08 · High, preventive | A shop entry with zero maximum stock, a malformed coordinate or duplicate item could reach economy math or deserialization. | Validate shop keys, ID sets, numeric arrays, stock, prices and known items against the shop catalog. Guard the stock divisor in the tick. | Invalid position, stock ceiling and duplicate catalog rows are rejected. |
| PE-09 · High, preventive | A modified save could combine a finished campaign without all stamps, invented birds, duplicate journal entries or ownership of furniture without a flat. | Enforce travel, progress and ownership relationships and validate wildlife against visited districts. | Tests reject invented and duplicate birds. The campaign still records all 20 species. |
| PE-10 · High | Interrupt a save after a complete temporary file has been written and the main file is absent. Previously only the backup was searched. | Prefer a valid primary, then a checksum-valid staged file, then the previous backup. New saves are read back before rotation. | A staged schema-2 fixture recovers. A broken primary separately falls back to the previous balance. |
| PE-11 · Medium, preventive | A debug-signed Android export could expose the development console through a hardware keyboard. Test-only scenes are excluded from exports. | Limit the command console and automated journey entry point to editor builds. | Code review and release startup inspection. Physical keyboard on Android remains untested. |
| PE-12 · Medium, preventive | Two taps before redraw could address the same outdated menu action. A brief brake could also carry into a rebuilt world. | Clear menu targets immediately until redraw and reset the brake on world rebuild. Ownership checks protect repeat equipment actions. | Synthetic touch sequence and re-equipment tests. Rapid physical multitouch remains a device check. |
| PE-13 · Low | Android resource inspection reported a missing themed icon XML. The exporter moved the compiled data to the ordinary icon path. | Provide a monochrome launcher asset. Restore the second path only after matching the compiled template data, then align and re-sign the test APK. | Final package passes resource inspection, 16 KiB ZIP alignment and v2/v3 signing checks. |

## Defects caught while building this update

| ID | Trigger | Fix and retest |
|---|---|---|
| QA-01 | A receipt method named reference conflicted with a native Godot method. | Renamed it to order_id. All scanned resources now load. |
| QA-02 | Save migration rejected valid JSON numeric island IDs because array membership distinguished integers from floats. Fourteen journey assertions failed downstream. | Normalize visited IDs before membership checks. Repeated saving, taxi continuation, backup recovery and first launch now pass. |
| QA-03 | Replacing the live preview left four null material errors in Godot's headless renderer. | Release the rig mesh before detaching its obsolete preview. Repeated swaps now pass the log check. Errors are not filtered out. |
| QA-04 | The first studio render washed out faces and crowded the frame on tall models. | Reduced front and rim lighting, separated studio exposure from the island clock, adjusted camera distance and loosened the resting arm pose. Reviewed both full-body and close-up renders. |
| QA-05 | A pending payment could leave no recovery path after the user cancelled the app. | The merchant-only help page distinguishes a confirmed failure from a debit. Pending orders block duplicate handoffs. Only bank-confirmed failure should be cleared. Live cancellation still needs provider testing. |
| QA-06 | Early export automation clicked during asset loading, landing on the wrong page. | Repeated tests with longer loading windows and verified the resulting images. The Linux save confirms the female model and active parcel route. Actual loading time on a phone remains unknown. |

## New feature acceptance

| Player action or risk | Expected result | Tested result |
|---|---|---|
| Choose a character, edit twice and retry | Initial selection free. Same name consumes nothing. A third distinct rename is blocked for that journey. | Passed, including a save and reload. Unicode validation passed for a Devanagari sample. Glyph display depends on fonts. |
| Select a selfie, then back out | The original image stays outside save state. Manual choices remain available. | Synthetic PNG and JPEG swatches matched. Truncated and oversized inputs were refused. Cancelling left the saved palette unchanged. Native chooser and EXIF rotation require device checks. |
| Buy and switch items | One debit per unlock. Vehicle and planter prerequisites apply. Gear can be stored and equipped again. | All five credit items persisted. Fox, fawn, planter and estate model paths were exercised. Repeat equip did not charge. |
| Follow multiple stories | Three distinct stops per route. Choices alter the second stop, skill and ending. A location mismatch cannot pay. | 4 districts × 36 episode seeds × 2 choices produced 288 valid route checks. Both choices were played through on successive stories, with mid-story reloads. This count includes repeated templates. |
| Meet a neighbor again | One conversation reward per game day and an apple on every third visit when there is room. | The same-day retry gave no extra gift. The third-day gift occurred once. Story cast placement matched the named resident. |
| Preview or claim a finish | A preview cannot grant ownership. Another profile or SKU cannot reuse a valid receipt. | Default checkout is disabled. A disposable merchant signature passed the real client verifier. Cross-profile and cross-item variants failed. |
| Duplicate financial records | Reject mismatched amounts, recipient, reference, reused credits, unsupported IDs and reversed orders. | Five Python tests, including six concurrent attempts against the same synthetic ledger, passed. No live funding or banking application was involved. |

## Reproduce and triage

1. Check out the production branch. Use Godot 4.7.2, Python 3.10+, OpenSSL and GNU timeout. Run `bash game-client/tools/verify.sh`. The runner isolates its data. Do not run destructive test fixtures on a player profile.
2. Inspect the completion markers. The final local run checked **9 JSON files, 40 service points, 110 resources, 14 core/save/time assertions, 1,038 journey assertions and 5 merchant tests**. Zero failures were reported. Counts include UI bounds assertions, not unique bugs or users.
3. Run an isolated graphical pass with the [capture instructions](game-client/tests/README.md). Check the [studio](docs/stories/creator.jpg), [wardrobe](docs/stories/look.jpg), [story](docs/stories/story.jpg), [choices](docs/stories/choice0.jpg) and [shop](docs/stories/shop.jpg). Inspect hand placement, toe contact, outfit clipping, readability and text overflow.
4. For a reproducible defect record the exact build checksum, platform, orientation, island, game day, objective, actions and expected versus actual outcome. Collect a cropped screenshot with permission. Keep photos, private names, banking identifiers and keys out of reports.
5. Stop distribution for save loss, unauthorized payment prompts, receipt errors or startup failures. Preserve a copy of all three local save generations before recovery. Restore earlier builds only with their matching backup. Version 2 clients cannot consume a version 3 snapshot. Do not uninstall an older Android build to test this APK.
6. Add a failing regression case, fix the smallest responsible layer, rerun all gates and update this register. Reproduce on the affected device before closing a platform-specific issue.

## Open issues and next acceptance gates

| Owner | Open risk | Next check and release decision |
|---|---|---|
| Mobile QA | Android APK is debug-signed, ARM64 only. Keyboard, native picker, back gestures, resuming, heat, memory and cutout layout are unverified on hardware. | Test a low-memory and a current handset in landscape. Try a rotated phone portrait, denied file access, cancellation, a 16 MP file, one-handed input, a 30-minute session and relaunch. Target sustained 30 FPS for the low setting. No frame-rate claim yet. |
| Desktop QA | Windows executable is unsigned and unexecuted here. Linux was tested using software graphics. | Verify on Windows x64, including a clean install, unusual user paths, focus loss and save recovery. Benchmark actual devices before announcing supported specs. |
| Web QA | WebKitGTK ran over local HTTP. Persistent storage, browser photo selection, touch keyboards and audio are unverified across mobile browsers. | Check Android Chrome and iOS Safari, reload using the same origin, test storage denial and tab dismissal. The test host had no usable audio output. |
| Art and design | Shared rigs, some repeated faces, scheduled movement, occasional clipping and outdoor-only buildings limit realism. Phone stories reuse six authored plots. | Add variation only after profiling. Review clothing intersections, parked cars, follows around corners and addressable interiors. Conduct playtests to measure whether people understand choices. |
| Operations | A local save can be copied, reset or modified. Two renames are per journey. No cloud recovery or competitive integrity guarantees. | Keep the build single-player. Before accounts or competition, define authoritative progression, deletion, consent and an appeal route. |
| Finance and support | VPA control, merchant acceptance, refund operations, recognized references, user recovery and storefront terms remain open. An offline signature cannot revoke an already copied entitlement. | Keep payments off. Complete the [merchant checklist](gateway/README.md) and run an approved end-to-end test before enabling sales. |
| Research | Difficulty, repeat play, comfort, pricing acceptance and demand have not been measured with real players. | Ask voluntary testers to create a character, finish a shift, find a story and equip a pet without coaching. Count task failures and time to first reward. Address confusion before expanding monetization. |
