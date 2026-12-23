# Project Earth · Noida

**LumineerCo · P01 save recovery · Android test 0.5.0-p01 · 21 December 2026**

P01 adds a **Backups** button on the title screen. Export a private copy, check the progress in a selected file, restore the previous checkpoint or review a damaged save. The test app installs separately from Noida 0.4.1. Keep the previous app installed. Its private files cannot be transferred automatically.

[Player guide](PLAYER-GUIDE.md) · [Production log](PRODUCTION.md) · [Save format and tests](qa/p01/README.md) · [Test APK verification](qa/p01/SIGNING.md)

## Published reference · 0.4.1

The link below opens the earlier release. P01 is a separate test build.

**[Download Project Earth for Android ARM64](https://github.com/LumineerCo/Project-Earth/releases/download/v0.4.1-alpha/ProjectEarth-Noida-0.4.1-arm64.apk)** · [Release notes and SHA-256](https://github.com/LumineerCo/Project-Earth/releases/tag/v0.4.1-alpha)

**Android ARM64 · minimum API 24 · 64.5 MiB.** The installer uses a one-time test certificate. It installs separately from Stories and Noida 0.4.0. Keep the earlier app if you want to keep its saves. No account or payment is needed. Only the APK is published as a player download.

![Electronic City street in the morning, rendered in the game](docs/noida/street.jpg)

Begin a shift at Electronic City Metro in Noida. Deliver parts, fix a test bench, earn your first flat and help Asha reconnect a neighbourhood tech hub. Take an auto, drive an EV or walk. At the end of the seven-step campaign, keep running your business or follow a resident’s story.

**Play** — choose **Explore Noida → Begin journey → Metro desk → Courier**. For a ride, open **Phone → Book auto**. For your main objective, open **Phone → City life**. On slower phones, try **Pause → Settings → Graphics → Eco**. You can play offline. Online weather requires a separate tap.

[Player guide](PLAYER-GUIDE.md) · [Production record](PRODUCTION.md) · [Defects and fixes](BUGS-AND-SOLUTIONS.md) · [Credits](ART-CREDITS.md) · [Original plans](Plan%20Docs/Stages.md)

| Character studio | Portrait preview |
|---|---|
| ![Male character in live studio](docs/noida/aman.jpg) | ![Female character with close-up enabled](docs/noida/kavya.jpg) |
| **Street map** | **Inside the flat** |
| ![Numbered stops in Sector 63](docs/noida/sector-map.jpg) | ![A walkable room after purchase](docs/noida/flat.jpg) |
| **First shift** | **Tech hub** |
| ![The starting controls](docs/noida/morning.jpg) | ![Buildings around the hub](docs/noida/hub.jpg) |

These are game captures. Some show the camera with **View** enabled and time set for testing. The offline map contains 613 building outlines, 349 street and path sections, four rail fragments and four green areas in about 2.50 km². Streets and building data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The [derived map](game-client/sector/noida.json) and [conversion code](game-client/tools/build_sector.py) are available here. Weather can optionally use [Open-Meteo](https://open-meteo.com/).

The new default characters use 78-joint rigs. A selfie can suggest editable palette presets on the device. The game cannot reconstruct a person from a photo. A live 3D camera, procedural animation and textured surfaces give the scene depth. The buildings use estimated heights where needed. The interior, shops, transit and people are fictional. Trains move past the station. Only the auto and EV provide transport. This early district is unsuitable for navigation.

## The First Crossing

Choose **Explore the islands** or **Continue islands** for the original campaign with its own save.

A storm cut the ferry route. Take a courier shift in Nova City, restore the signals in Harbor Bay and Summit Peak, and bring the first harvest home from Greenfield. After the crossing you can keep trading, earning and exploring.

## Stories and characters

Choose an avatar, rotate the live model and adjust skin, hair, height and outfit. An optional selfie matches preset colors locally. The phone opens six branching side stories in each campaign, a shop, a journal and controls. Walk with a fox or fawn, drive the touring EV and decorate your flat using earned credits.

| Character studio | Branching stories |
|---|---|
| ![Character selection](docs/stories/female.jpg) | ![How should we save the mail?](docs/stories/choice0.jpg) |
| **New trail jacket** | **Island shop** |
| ![Alternate model and portrait framing](docs/stories/jacket.jpg) | ![Items for earned credits](docs/stories/shop.jpg) |

Read the [bug report and solutions](BUGS-AND-SOLUTIONS.md) for reproduction steps, fixes and remaining risks. The [open-source UPI component](gateway/README.md) uses manual bank reconciliation and signed receipts. Real-money checkout is disabled in this alpha. Do not send funds.

## Explore the streets

Drag across the street to look around. Pinch or use the mouse wheel to zoom. The controls move relative to the camera. Tap **Center** or press **R** to move behind the character. Tap **View** or press **C** to hide the interface. Tap again to return.

| The courier at street level | The electric car |
|---|---|
| ![The rigged player model](docs/street/portrait.jpg) | ![Vehicle, tyres and windows](docs/street/car.jpg) |
| **Nature trail** | **Signal Pier** |
| ![Fox, deer and trees](docs/street/park.jpg) | ![Dock and ferry](docs/street/pier.jpg) |

These are renders from the game. The camera test places the player at sample locations and hides the HUD. These earlier location examples are from 0.2.0. [This is the 0.3.0 starting view](docs/stories/play.jpg).

## Play from source

Open `game-client/project.godot` in Godot 4.7.2 and press **F5**. On touch devices use landscape. Pick a character, select **Begin journey**, tap **Metro desk** in Noida or **Dispatch** on the islands, or press **E**, then choose **Courier**. Follow the gold arrow to the market. Press **M** for destinations, **P** for the phone and **Esc** to pause.

On Linux run these commands from the repository root.

```bash
godot --headless --path game-client --import
godot --path game-client
```

## Verify and export

```bash
bash game-client/tools/verify.sh
```

This checks content, engine import, resource loading, camera input and a simulated campaign. The [production record](PRODUCTION.md) includes export instructions, platform limits and the recovery procedure. The Android package is co.lumineer.projectearth.noida. Noida and the islands use separate save slots.

This alpha has a reconstructed district in Noida, four fictional islands and local single-player saves. Apart from the owned Noida flat, buildings use exterior geometry and service menus. The larger shared world, online co-op, mod workshop and commercial launch remain in planning.

## P02 · Green Belt Trail
Version 0.6.0-p02 extends Noida's green belt with a bird hide and garden pavilion plus local graphics diagnostics and tiered camera, shadow and rain budgets. See [P02 production and verification](qa/p02/README.md). This test build has a separate Android package; previous saves can be imported as private backups.
