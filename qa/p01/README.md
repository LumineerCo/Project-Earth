# P01 · Player saves and recovery

**LumineerCo · 21 December 2026 · Engineering and automatic QA review by Codex**

This branch produces **Project Earth P01** on Android. It has a separate app ID, `co.lumineer.projectearth.p01`. The existing release has a different ID and a one-time signer. Keep that installation. The test build starts with its own slots and cannot open another app’s private storage. Version 4 files that are already accessible can be imported. The 0.4.1 release has no in-game export menu.

[Player controls](../../PLAYER-GUIDE.md) · [Reference](../p00/README.md) · [Signing procedure](SIGNING.md) · [Production record](../../PRODUCTION.md)

## 01.1 · Inventory

The in-game save limit is 2,097,152 bytes including the outer JSON envelope. Each envelope contains an exact JSON string in `body` and its SHA-256 in `digest`. This detects accidental damage. A player who controls the device can modify offline data. Never use this checksum as a receipt or a server authorization.

| Version 4 group | Fields retained and validated where relevant |
|---|---|
| Header | save_version, game_version, timestamp, world_seed |
| player_data | player_id, name, position, owned_properties, owned_vehicles, money, bank_balance, life. Use life for campaign ownership and money_system for balances. |
| life · location and travel | region, x, z, rides, car, driving, fuel, paint, miles, visited, pin |
| life · work and home | house, furniture, cafe, paid, last_shift, crop, harvests, job, step, shifts |
| life · progress and options | stamps, friends, birds, finished, sound, shadows, assist, plus, optional sector |
| life.plus | female, skin, hair, dye, height, changes, owned, outfit, wagon, pet, garden, look, hints, auto, active, serial, completed, stage, branch, optional paused, receipts, premium, order |
| life.sector · Noida only | chapter, start_day, settled, debt, support, earned, auto_day, compact, quality, visits, neighbors, climate. Neighbor entries hold balance, due, mood, goal and memory. |
| player_stats | stats, max_stats, level, skills, skill_xp, current_xp, total_xp |
| world_time | game_time_seconds, time_scale |
| money_system | cash, bank_balance, transaction_history. The bounded recent history cannot reconstruct lifetime earnings. |
| inventory_system | slots of item IDs and counts, max_slots, max_weight |
| phone | active_app, notifications |
| shops | shops keyed by shop ID with item inventory, pricing, stock, position, limits and service metadata |

## 01.2 · Identity independent of scenery

[SaveFacts.gd](../../game-client/scripts/save/SaveFacts.gd) projects the current campaign facts into a new `progress` record. Its fields are world_id, region_id, map_revision, generation, checkpoint_id and regions. Each region contains entities and events. The reader verifies the region records against the gameplay facts before accepting a checkpoint.

| Slot | Stable identifiers | Meaning |
|---|---|---|
| 0 | earth.islands · nova, harbor, summit, greenfield | Stable mapping for legacy region indices 0–3. Keep this order when loading old files. |
| 1 | earth.noida · sector63 | Chapter, neighbors and the Metro story remain independent from the island finale. |
| Home and business | nova.home, nova.cafe, sector63.home, sector63.cafe | The stable ID links to the player ID. Furnishing follows the home. |
| Workshop | sector63.ev.bench · sector63.bench.repaired | Chapter 2 records the repairer. Moving the bench preserves that fact. No new ownership of public equipment is awarded. |
| Other events | nova.ferry.launched, sector63.metro.open, region-specific landmark.restored | Each event is recorded once within its world. |

Revision 1 describes the shipped map. A future map change must retain identifiers, migrate removed entities explicitly and resolve a safe outdoor spawn. Existing collision checks can send an invalid spawn back to dispatch. The current format embeds a small regional projection in each checkpoint. It does not depend on external map files for transaction integrity.

## 01.3 · Read and migrate

1. Inspect the selected slot, staged file, backup and pending file. An unreadable, oversized, unsupported or future-version envelope that can be identified as incompatible locks the slot. The UI shows why. A malformed file with a valid fallback can recover. The other world remains accessible.
2. Read versions 2 and 3 only for historical island saves. Version 2 receives profile defaults. Version 3 keeps its profile. Accept version 4 for either matching campaign. Migration in memory adds a generation-zero identity without editing the original.
3. Validate the envelope, slot, world, statistics, inventory, economy, progress and region projection. Never infer a world from the filename. Check the existing signed cosmetic receipt rules. Require an explicit replacement if no checkpoint validates.
4. A successful new save publishes version 5. The normal rotation retains the immediately preceding generation. Export important history separately before further play.

## 01.4 · Commit and interruption protocol

[SaveManager.gd](../../game-client/scripts/save/SaveManager.gd) takes a draft, increments the highest generation in the slot and assigns a new checkpoint ID. It writes the regional projection to scratch, compares the bytes, then embeds the projection inside the complete checkpoint. It flushes, closes, rereads and validates the pending file before promotion. A single rename to the primary publishes the full set. Filesystem durability after sudden hardware power loss still depends on the device.

| Stop in the test writer | What a fresh process must reopen |
|---|---|
| Before write | Prior 500 credits and original name |
| Partial region data | Prior state. Scratch never supplies live state. |
| Region data verified | Prior state |
| Partial pending snapshot | Prior state |
| Pending snapshot verified | Prior state. Pending has no authority. |
| Primary rotated to backup | Verified staged replacement, 517 credits and the new name. Show recovery. |
| New primary published | New state without a recovery flag |
| Before clearing region scratch | Same new state |

When a staged file is the last good copy, the writer safeguards it before replacing the stage. A good primary remains authoritative over an unpublished stage. If the primary is missing or corrupt, the reader considers the stage and backup. A strictly newer verified backup wins over an older copy. Rejected primary, stage or backup bytes are copied by digest before a repair would overwrite them. If preservation fails, saving stops. Rejected copies stay in private storage and may consume space.

The editor tests inject short writes at 0, 4 and 128 bytes and obstruct staging paths with directories. These are simulated storage failures. The test does not fill a real phone. The two-process drill stages each stop, exits and checks the resulting files in a new process.

## 01.5 · Private backups

From the title, choose **Backups**, choose the campaign and select **Export a private copy**. Choose a new filename. The game reads the file back to verify it. Keep this plain JSON private. It contains the character, activity history and any receipt data. Never attach it to a public issue.

For recovery, select **Choose a backup to restore** or **Review previous checkpoint**. Inspect both characters, the world, chapter or stamp count, cash and shifts. **Cancel** leaves the current save untouched. **Restore selected file** commits the checked in-memory preview only if the target slot still matches its preview-time fingerprints. Continue to enter the restored world. A second confirmation requires a new preview.

**Copy diagnostic code** provides the build, slot and condition without the name, path or receipt. If a file requires a newer app, keep it and use a compatible version. If storage is full, free space outside the app, then retry. Do not clear application data.

## Checks and rollback

Run from the branch root on Linux with the pinned Godot editor, Python 3, Bash, GNU timeout and OpenSSL. The second invocation adds the ten P00 saves from the private reference evidence directory.

```sh
export GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64
bash game-client/tools/verify.sh
PE_FIXTURES=/path/to/rendered bash game-client/tools/verify.sh
```

[Recovery.gd](../../game-client/tests/Recovery.gd) runs the staged interruption and restart checks. [Journey.gd](../../game-client/tests/Journey.gd) tests the backup screens through live touch handlers. It supplies a chosen path directly for the OS dialog callback. Automated UI runs do not certify a particular Android file provider.

If recovery fails, stop distribution, leave the old installation in place, preserve the rejected file privately, and restore the known good generation through a compatible reader. Do not install an older reader over version 5 files. For development rollback, check out the [frozen P00 code](https://github.com/LumineerCo/Project-Earth/tree/6a9879a2510ca566aba1c9b6ef50f77d32eeb761) with its isolated profile. The original P00 runner deliberately rejects a changed source tree.
