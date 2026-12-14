# Project Earth checks

Run `bash game-client/tools/verify.sh` from the repository root on Linux with Python 3.10+, OpenSSL, GNU timeout and Godot 4.7.2 available. For a custom binary set `GODOT=/path/to/godot`. The runner isolates user data in a fresh temporary XDG directory, imports the project, runs the suites and checks both exit status and logs.

- `tools/check_content.py` checks the actual JSON schemas and the service, item, resident, bird and job relationships.
- `tests/Scan.tscn` loads scripts, scenes and resources, then runs the existing core, save and clock suites in a live tree.
- `tests/Journey.gd` runs through the normal boot scene. It combines synthetic input with direct gameplay calls and grid-based movement. It tests negative cases, corrupt saves, returning to the title and continuing after the ending.
- Adding `--capture` after the user-argument separator with a display produces a set of frames for visual review. Set CAPTURE_DIR to an existing, empty directory outside the project. See [the production record](../../PRODUCTION.md).

The test runner also checks merchant reconciliation with a temporary SQLite ledger and RSA key. A signed synthetic receipt is checked directly by the client. No bank or payment app is called. See [the defect register](../../BUGS-AND-SOLUTIONS.md) for the full scope.

A failed script can still leave an engine process with a zero exit code. Missing completion markers or engine errors fail the wrapper. A passing run proves the stated checks on that engine and host. It does not certify other operating systems or physical controls.

## Camera and gallery

The 0.2.0 journey tests mixed stick, camera and pinch input. Run the separate gallery in a disposable profile from the game-client directory with a display. It places the avatar in representative locations and exits before the full journey. Use the normal verifier as the release check.

```bash
qa_root="$(mktemp -d)"
mkdir -p "$qa_root/images"
XDG_DATA_HOME="$qa_root/user" CAPTURE_DIR="$qa_root/images" \
  godot --resolution 1440x810 --fixed-fps 60 --quit-after 480 -- --journey-test --capture --gallery
```
