# Project Earth • Defect register and test report

**LumineerCo | 0.3.0 alpha | 14 December 2026 | Reviewed baseline 450bbe3**

**Decision — suitable for closed offline playtesting. Hold public sales.** Critical remaining work includes merchant and recovery readiness, real Android input and performance testing, Windows execution and visual polish. No production approval or claim of a bug-free game follows from the automated run.

[Player instructions](PLAYER-GUIDE.md) · [Production record](PRODUCTION.md) · [Merchant controls](gateway/README.md) · [Package fingerprints](docs/SHA256SUMS)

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
