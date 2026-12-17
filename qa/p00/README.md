# P00 · Playable reference

**LumineerCo · Project Earth · 17 December 2026 · Automated QA review by Codex**

**Decision — use v0.4.1-alpha as the comparison build for P01.** The clean production checks passed. The replay follows both campaigns through their endings and reopens ten synthetic checkpoints. There was no handset run or new Android release. Keep the installed game and its saves in place.

[Production record](../../PRODUCTION.md) · [All 64 original plans](PLAN-CROSSWALK.md) · [Release](https://github.com/LumineerCo/Project-Earth/releases/tag/v0.4.1-alpha)

## What was measured

| Work card | Evidence and result |
|---|---|
| 00.1 · Reference | Compared all 220 files in the game client and gateway across the release and later report. Verified the downloaded APK, certificate, manifest and alignment. |
| 00.2 · Checkpoints | Five synthetic saves per campaign. All ten passed digest, slot validation, load, save and second load in a fresh restore process. |
| 00.3 · Repeatable routes | The 157 recorded actions include the Metro desk delivery, taxi pickup and drop, and first ferry ending. Twelve save layouts per campaign passed 282 assertions in total. |
| 00.4 · Original checks | Clean import, 114 resources, 1,515 gameplay assertions and 5 merchant tests passed. The smaller 6, 3 and 5 check groups also passed. |
| 00.5 · Narrow screen | 1,603 headless replay checks and 1,612 rendered checks including 9 captures. The two runs matched on actions and observed before/after states. |
| 00.6 · Planning | The [decision table](PLAN-CROSSWALK.md) maps every original Markdown path to a responsible role and next decision. Online features remain deferred. |

Counts overlap between runs. The extra replay checks include repeated checks of controls, not unique features. The original suite runs first on unchanged game files.

## What to preserve

| Reference | Value |
|---|---|
| Published tag | [65a943e](https://github.com/LumineerCo/Project-Earth/commit/65a943ef54440f33b13ef68710f2d49c27a75a3c) · v0.4.1-alpha |
| Later production report | [a813bab](https://github.com/LumineerCo/Project-Earth/commit/a813bab36a155742f9dd9d18889513dc35522be1) · production/nova-city |
| Linux editor | `4.7.2.stable.official.ed1daf0bf` · editor ZIP matched the [workflow SHA-512](../../.github/workflows/validate.yml) |
| Android | `co.lumineer.projectearth.noida` · code 5 · ARM64 · minimum API 24 · target 36 · Internet permission only |
| APK | [ProjectEarth-Noida-0.4.1-arm64.apk](https://github.com/LumineerCo/Project-Earth/releases/download/v0.4.1-alpha/ProjectEarth-Noida-0.4.1-arm64.apk) · 67,616,268 bytes · signature v2 and v3 · one signer · ZIP alignment check at 16 KiB |
| APK SHA-256 | `433df3cce22df5b3a4a03b37487e9c49474df9178739ec538d9f1ce654c424ce` |
| Signer certificate SHA-256 | `ef8c08e2f87e2d27883585c3d27d91effcfb756802d90f69270e8e3e36c70eb4` |

The certificate identifies the release. It does not show that the signing key is still available. Confirm custody and test an upgrade on a disposable package before promising an in-place update.

## How to reproduce

Use a clean Linux checkout of this revision. Provide Python 3.10+, Bash, GNU timeout, OpenSSL and the Linux editor verified by the workflow. Select a new output folder outside the checkout. The first command below runs the source checks. The second also verifies a local release APK using Android build tools 36 and records frames on an available display.

```sh
export GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64
python3 qa/p00/run.py --out /tmp/earth-reference
python3 qa/p00/run.py --render --out /tmp/earth-screen \
  --apk /path/to/ProjectEarth-Noida-0.4.1-arm64.apk \
  --tools "$ANDROID_HOME/build-tools/36.0.0"
(cd /tmp/earth-screen && sha256sum --check SHA256SUMS)
```

1. [run.py](run.py) requires the pinned version and a matching digest of the game and gateway source. It ignores Godot import caches and Python bytecode folders. It refuses existing output directories. Keep this revision as the control when testing later code.
2. The runner copies only the verified inputs to temporary storage. It runs the original [validation script](../../game-client/tools/verify.sh) before replacing the editor journey entry point in that temporary copy. It retains the entire engine stream including shutdown.
3. [Replay.gd](Replay.gd) uses the production scene, HUD, movement and save code. It sets a synthetic name and ID per slot, world seed 215 and a 09:00 start. The crop wait advances by one game crop interval. Money comes from gameplay. Save timestamps and digests can vary between runs.
4. [Restore.gd](Restore.gd) runs in another process and profile, rebuilding each disk layout in its own directory. It verifies the active job, story branch, world, chapter, coordinates, money, home, furniture, driving and progress. It also checks the other slot stays byte-identical in each recovery case.
5. The runner checks the ordered actions and checkpoint states against fixed fingerprints. It writes `passed.json` only after all required checks succeed. An omitted APK is marked as such. Unexplained changes stop the comparison. Retain the failing log and reproduce against the same inputs before considering a new reference.

### Evidence guide

| Output | How to use it |
|---|---|
| `source.json`, `passed.json`, `SHA256SUMS` | Verify source inventory, scope and per-file hashes. |
| `reference.log`, `import.log`, `scan.log`, `journey.log` | Inspect the original test counts and shutdown messages. |
| `inputs.json`, `replay.log`, nine PNGs in rendered mode | Inspect before and after states. Each touch has a logical coordinate in headless mode or a screen pixel in rendered mode. |
| `fixtures.json`, ten save files | Look up the slot, file digest and scene at capture. Use disposable test profiles only. |
| `interruption.json`, `restore.log` | Review all ten load tests and each staged file layout, selection and repair result. |
| `badging.log`, `apksigner.log`, `zipalign.log` | Optional binary checks. A successful non-verbose zipalign can leave an empty log. |

The evidence archive stays separate from Git and the Android release. The runner changes no game files in this checkout. To undo a trial, discard its temporary copy and use the pinned production revision. Do not delete a player's app or save folder.

## Route expectations

Numbers are one-based event positions in `inputs.json`. All balances are game credits.

| Route | Before | Action and expected result |
|---|---|---|
| Noida · Metro desk to market | Chapter 0, 500 | Accept the parcel at 79. Phone → Routes → Market costs 5 at 82. Hand over the parcel at 84 for 125. Chapter 1 starts with 620. |
| Islands · taxi | The delivery leaves 625. Buying the car costs 350 and seats the player. | Park at 13. Accept the job at 16 and board at the terminal at 18. Pickup at 20 advances to step 1 with 275. Drive home and drop off at 23 for 265. Park with 540. |
| Islands · first ferry | Four restored destinations, 920 | Three restorations pay 100 each. Plant at 45, advance 2,400 game seconds and harvest at 47 for 80. Return by crew flight. Launch at 53 to see the ending with 1,520. This unlock is a story event. |
| Noida · final stop | Chapter 6, 435 | Meet Asha at the terminal. Event 153 adds 500 and reaches chapter 7. The island completion flag remains false in this slot. |
| Interrupted save | One valid primary A, verified replacement B | Before rotation the primary wins. Between rotation and commit the staged B wins over backup A. After commit B is primary. A recovery must allow a fresh save and direct reload. |

The touch sequence has 141 button presses. Each press checks the visible hit target and sends touch down and up through the live input handler. Another 16 transitions use collision-aware routes and the game's movement function. Joystick movement, camera drag and release are checked separately. This exercises touch equivalents for these journeys. It does not simulate a person manually steering the full distance.

### What the fixtures represent

| Slot | Start | Mid-activity | Home | Side story | Ending |
|---|---|---|---|---|---|
| 0 · islands | Dispatch, 500 | Passenger aboard, 275 | Furnished home menu, 550 | Café, branch 0, stage 1, 550 | Dispatch, four stamps, 1,520 |
| 1 · Noida | Metro desk, 500 | Market, chapter 1, 620 | Inside flat, chapter 3, 55 | Café, branch 1, stage 1, 45 | Terminal, chapter 7, 935 |

The island campaign offers a home menu. Its side story is recorded after the ferry ending. Noida permits walking inside the flat. Its checkpoint stores ownership and the exterior position. The in-game exit and Continue route returns outside. A captured menu or interior is context, not a promise to restore the camera or screen.

### Selection and repair

Each case is repeated with A = fresh start and B = taxi pickup or market delivery. C is the other campaign, X is a truncated file, and a dash means no file. Each read must preserve all source files. On rejection the live session must also be unchanged.

| Stop | Primary | .pending | .tmp | .bak | Expected read |
|---|:---:|:---:|:---:|:---:|---|
| Stable | A | – | – | – | A |
| Interrupted write | A | X | – | – | A |
| Pending closed | A | B | – | – | A |
| Staged | A | – | B | – | A |
| Backup rotated | – | – | B | A | B recovered |
| Committed | B | – | – | A | B |
| Damaged primary | X | – | – | A | A recovered |
| Wrong campaign | C | – | – | A | A recovered |
| First verified stage | – | – | B | – | B recovered |
| Two bad copies | X | – | X | A | A recovered |
| Unverified only | – | B | – | – | Reject |
| All damaged | X | – | X | X | Reject |

## Review notes and limits

- The review host ran Debian 13, Godot Compatibility, Mesa llvmpipe and an 800 × 450 window at a fixed simulation rate. About 6.5 GiB remained free during review. The renderer warned that V-Sync control was unavailable. The previous [GL shutdown issue](../../BUGS-AND-SOLUTIONS.md) did not appear on this route. Keep it open for the original resolutions and Android devices.
- The first metadata probe used the legacy Android packaging tool. It stopped without complete output. The final runner uses AAPT2, requires the expected permission list and passed on the verified APK. Both clean runs retained their shutdown logs.
- Inspect the small objective text and the large vehicle roof in the taxi frame on a handset. In P02 measure readability and steering visibility before changing camera distance or text size. No device FPS, touch comfort, thermal, sound or battery result follows from these tests.
- The file layouts model interrupted writes in version 4. P01 still needs migration, storage exhaustion, export and import previews, and a same-key upgrade trial. No real-money transfer, signing material, personal photo or user profile is needed for P00.
