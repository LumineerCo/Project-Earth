# Project Earth · The First Crossing

**LumineerCo | Playable offline alpha 0.1.0 | Godot 4.7.2**

![The Nova City waterfront and ferry at the start of the campaign](docs/screens/title.png)

A storm cut the ferry route. Take a courier shift in Nova City, restore the signals in Harbor Bay and Summit Peak, and bring the first harvest home from Greenfield. After the first crossing you can keep trading, earning, exploring and building a life.

[Player guide](PLAYER-GUIDE.md) · [Production record and risk register](PRODUCTION.md) · [Build checksums](docs/SHA256SUMS) · [Original plans](Plan%20Docs/Stages.md)

## Play from source

Open `game-client/project.godot` in Godot 4.7.2 and press **F5**. On touch devices use landscape. Start a journey and tap **Dispatch** or press **E**. Select **Courier** and follow the gold arrow to the market. Press **M** for destinations, **P** for the phone and **Esc** to pause.

| Street view | Map and route selection |
|---|---|
| ![Meeting Mira beside the first dispatch pad](docs/screens/play.png) | ![Navigating the island from a numbered map](docs/screens/map.png) |

For a Linux command-line start from the repository root, run the following.

```bash
godot --headless --path game-client --import
godot --path game-client
```

## Verify and export

```bash
bash game-client/tools/verify.sh
```

This runs content validation, an engine import, the resource scan, three original test suites and a full simulated journey. See [production and QA](PRODUCTION.md) for export commands, device limitations and recovery steps.

This alpha uses four compact 3D districts. The much larger shared world, online co-op, mod workshop and commercial launch remain in development planning. The game does not contact a server. The design documents describe targets and may refer to systems absent from this build.
