# Project Earth · The First Crossing

**LumineerCo | Offline 3D alpha 0.2.0 | Godot 4.7.2 | 13 December 2026**

![The player on a Nova City street beside Dispatch](docs/street/street.jpg)

A storm cut the ferry route. Take a courier shift in Nova City, restore the signals in Harbor Bay and Summit Peak, and bring the first harvest home from Greenfield. After the crossing you can keep trading, earning and exploring.

[Player guide](PLAYER-GUIDE.md) · [Production record](PRODUCTION.md) · [Asset credits](ART-CREDITS.md) · [Build fingerprints](docs/SHA256SUMS) · [Original plans](Plan%20Docs/Stages.md)

## See the new world

Drag across the street to look around. Pinch or use the mouse wheel to zoom. The controls move relative to the camera. Tap **Center** or press **R** to move behind the character. Tap **View** or press **C** to hide the interface. Tap again to return.

| The courier at street level | The electric car |
|---|---|
| ![The rigged player model](docs/street/portrait.jpg) | ![Vehicle, tyres and windows](docs/street/car.jpg) |
| **Nature trail** | **Signal Pier** |
| ![Fox, deer and trees](docs/street/park.jpg) | ![Dock and ferry](docs/street/pier.jpg) |

These are renders from the game. The camera test places the player at sample locations and hides the HUD. [This is the normal starting view](docs/street/play.jpg).

## Play from source

Open `game-client/project.godot` in Godot 4.7.2 and press **F5**. On touch devices use landscape. Start a journey, tap **Dispatch** or press **E**, then choose **Courier**. Follow the gold arrow to the market. Press **M** for destinations, **P** for the phone and **Esc** to pause.

On Linux run these commands from the repository root.

```bash
godot --headless --path game-client --import
godot --path game-client
```

## Verify and export

```bash
bash game-client/tools/verify.sh
```

This checks content, engine import, resource loading, camera input and a simulated campaign. The [production record](PRODUCTION.md) includes export instructions, platform limits and the recovery procedure. The Android test application has a new package ID and a separate save.

This alpha has four compact 3D districts and local single-player saves. Buildings use exterior geometry and service menus. The larger shared world, online co-op, mod workshop and commercial launch remain in planning.
