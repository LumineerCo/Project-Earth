"""Freeze the Project Earth v0.4.1-alpha reference on Linux using disposable profiles."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ENGINE = "4.7.2.stable.official.ed1daf0bf"
SOURCE = "cc83569b78972e6c845ef6e1d20b7d6bd070313147546d19b03dbf09df42d400"
ROUTE = "d756ea54b23b4f3808f16b40514bb7448a34cbf1c33245c462c12c57955b4773"
FIXTURES = "0aa90e27c02647ff0323211b1b62d56ede5ba3528cf3d895971b4f7f8fb3fd11"
APK = "433df3cce22df5b3a4a03b37487e9c49474df9178739ec538d9f1ce654c424ce"
CERT = "ef8c08e2f87e2d27883585c3d27d91effcfb756802d90f69270e8e3e36c70eb4"
FRAMES = {"title", "islands-street", "ferry-offer", "taxi", "noida-street",
          "settings", "metro-job", "noida-flat", "noida-finale"}
ERRORS = re.compile(r"ERROR:|^FAIL |LOAD FAILED|instances were leaked", re.M)


def require(ok, reason):
    if not ok:
        raise SystemExit("P00 stopped. " + reason)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def fingerprint(data):
    raw = json.dumps(data, sort_keys=True, separators=(",", ":")).encode()
    return hashlib.sha256(raw).hexdigest()


def execute(args, cwd, env, log, limit=180):
    with log.open("wb") as stream:
        result = subprocess.run(args, cwd=cwd, env=env, stdout=stream,
                                stderr=subprocess.STDOUT, timeout=limit, check=False)
    text = log.read_text(errors="replace")
    require(result.returncode == 0 and not ERRORS.search(text), f"Inspect {log}")
    return text


def check_apk(apk, tools, env, out):
    require(digest(apk) == APK, "APK digest changed.")
    cert = execute([tools / "apksigner", "verify", "--verbose", "--print-certs", apk],
                   out, env, out / "apksigner.log")
    require("Number of signers: 1" in cert and
            f"Signer #1 certificate SHA-256 digest: {CERT}" in cert and
            all(re.search(f"Verified using v{i} .*: true", cert) for i in (2, 3)),
            "Unexpected APK certificate or scheme.")
    execute([tools / "zipalign", "-c", "-P", "16", "4", apk], out, env, out / "zipalign.log")
    data = execute([tools / "aapt2", "dump", "badging", apk], out, env, out / "badging.log")
    require(all(s in data for s in ("name='co.lumineer.projectearth.noida'", "versionCode='5'",
                                    "versionName='0.4.1-alpha'", "minSdkVersion:'24'",
                                    "targetSdkVersion:'36'", "native-code: 'arm64-v8a'"))
            and "application-debuggable" not in data
            and re.findall(r"^uses-permission: (.*)$", data, re.M) == ["name='android.permission.INTERNET'"], "Unexpected Android metadata.")
    return {"sha256": APK, "certificate": CERT, "aligned_16k": True, "v2_v3": True}


def prepare(tmp, out):
    files = {}
    for name in ("game-client", "gateway"):
        source = ROOT / name
        for item in source.rglob("*"):
            relative = item.relative_to(ROOT)
            if any(part in (".godot", "__pycache__") for part in relative.parts):
                continue
            require(not item.is_symlink(), "Use an unmodified checkout.")
            if item.is_file():
                files[relative.as_posix()] = digest(item)
    require(fingerprint(files) == SOURCE, "Game or gateway changed. Use a clean frozen checkout.")
    for relative in files:
        target = tmp / relative
        target.parent.mkdir(exist_ok=True, parents=True)
        shutil.copy2(ROOT / relative, target)
        require(digest(target) == files[relative], "File changed during copy.")
    (out / "source.json").write_text(json.dumps(files, sort_keys=True, indent=2) + "\n")


def baseline(tmp, engine, env, out):
    # The release script normally removes engine logs. Mirror each raw stream first.
    wrapper = tmp / "capture.sh"
    wrapper.write_text("""#!/usr/bin/env bash
set -eo pipefail
case "$*" in *--import*) part=import;; *Scan.tscn*) part=scan;; *) part=journey;; esac
"$P00_GODOT" "$@" 2>&1 | tee "$P00_LOGS/$part.log"
""")
    wrapper.chmod(0o700)
    run_env = dict(env, GODOT=str(wrapper), P00_GODOT=str(engine), P00_LOGS=str(out))
    log = execute(["bash", "game-client/tools/verify.sh"], tmp, run_env, out / "reference.log", 420)
    require(all(flag in log for flag in ("Ran 5 tests", "SCAN COMPLETE • 114 resources • 0 failures",
                "JOURNEY COMPLETE • 1515 passed • 0 failed", "Project Earth validation passed.")),
            "Reference count changed. Inspect reference.log.")
    for name in ("import", "scan", "journey"):
        require((out / (name + ".log")).stat().st_size > 0, "Missing raw reference log.")


def run_replays(tmp, out, engine, env, render):
    game = tmp / "game-client"
    entry = game / "scripts/core/Game.gd"
    original = entry.read_text()
    token = 'load("res://tests/Journey.gd")'
    require(original.count(token) == 1, "Journey entry point changed.")
    for script, checks in (("Replay", 1612 if render else 1603), ("Restore", 282)):
        name = script.lower()
        shutil.copyfile(HERE / (script + ".gd"), game / "tests" / (script + ".gd"))
        entry.write_text(original.replace(token, token.replace("Journey", script)))
        flags = [] if render and name == "replay" else ["--headless"]
        profile = tmp / name
        run_env = dict(env, PE_REPLAY=str(out), XDG_DATA_HOME=str(profile / "data"),
                       XDG_CONFIG_HOME=str(profile / "config"), XDG_CACHE_HOME=str(profile / "cache"))
        args = [engine, *flags, "--audio-driver", "Dummy", "--resolution", "800x450",
                "--fixed-fps", "60", "--quit-after", "900", "--", "--journey-test"]
        log = execute(args, game, run_env, out / (name + ".log"), 900)
        require(f"P00 {script.upper()} COMPLETE • {checks} passed • 0 failed" in log,
                f"Missing or changed {name} result.")
        print(next(line for line in log.splitlines() if line.startswith("P00 ")))


def validate(out, render):
    actions = json.loads((out / "inputs.json").read_text())
    samples = json.loads((out / "fixtures.json").read_text())
    results = json.loads((out / "interruption.json").read_text())
    require(fingerprint([{k: a[k] for k in ("action", "before", "after")} for a in actions]) == ROUTE,
            "The 157 actions or recorded gameplay states differ from the baseline.")
    require(fingerprint([{k: s[k] for k in ("file", "slot", "state")} for s in samples]) == FIXTURES,
            "The checkpoint states differ from the baseline.")
    for sample in samples:
        file = out / sample["file"]
        require(file.stat().st_size <= 2097152 and digest(file) == sample["sha256"],
                f"Size or digest mismatch in {file.name}.")
    require(len(results["reloads"]) == 10 and all(r["loaded"] and r["round_trip"]
            for r in results["reloads"]), "Checkpoint replay failed.")
    require(len(results["interruptions"]) == 24 and all(r["pass"] for r in results["interruptions"]),
            "Recovery test failed.")
    if render:
        frames = list(out.glob("*.png"))
        require({p.stem for p in frames} == FRAMES and
                all(p.read_bytes()[16:24] == bytes.fromhex("00000320000001c2") for p in frames),
                "Expected nine 800 x 450 captures.")
        touches = [a["touch_px"] for a in actions if "touch_px" in a]
        require(len(touches) == 141 and all(0 <= x < 800 and 0 <= y < 450 for x, y in touches),
                "Screen coordinate out of bounds.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True, help="new evidence directory outside repository")
    parser.add_argument("--render", action="store_true", help="requires an 800 x 450 capable display")
    parser.add_argument("--apk", type=Path)
    parser.add_argument("--tools", type=Path, help="Android build-tools folder")
    args = parser.parse_args()
    require(bool(args.apk) == bool(args.tools), "Use --apk and --tools together.")
    out = args.out.resolve()
    require(ROOT != out and ROOT not in out.parents and not out.exists(),
            "Select a new output path outside this checkout.")
    engine = shutil.which(os.environ.get("GODOT", "godot"))
    require(engine, "Set GODOT to the pinned Linux editor.")
    engine = Path(engine).resolve()
    version = subprocess.check_output([engine, "--version"], text=True, timeout=20).strip()
    require(version == ENGINE, f"Expected {ENGINE}, received {version}.")
    out.mkdir(mode=0o700, parents=True)
    env = os.environ.copy()
    for key in ("PE_QA", "PE_REPLAY", "CAPTURE_DIR", "GODOT"):
        env.pop(key, None)
    report = {"engine": version, "rendered": args.render, "apk": "not supplied",
              "source": SOURCE, "route": ROUTE, "fixture_states": FIXTURES}
    if args.apk:
        report["apk"] = check_apk(args.apk.resolve(), args.tools.resolve(), env, out)
    with tempfile.TemporaryDirectory(prefix="p00-") as folder:
        tmp = Path(folder)
        prepare(tmp, out)
        baseline(tmp, engine, env, out)
        run_replays(tmp, out, engine, env, args.render)
        validate(out, args.render)
    (out / "passed.json").write_text(json.dumps(report, indent=2) + "\n")
    (out / "SHA256SUMS").write_text("".join(f"{digest(p)}  {p.name}\n" for p in sorted(out.iterdir())
                                            if p.is_file() and p.name != "SHA256SUMS"))
    print(f"P00 checks passed. Evidence in {out}")


if __name__ == "__main__":
    main()
