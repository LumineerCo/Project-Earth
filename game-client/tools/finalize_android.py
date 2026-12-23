"""Finalize the ARM64 test or release build with both compiled launcher resource paths."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("apk", type=Path)
parser.add_argument("output", type=Path)
parser.add_argument("--template", type=Path, required=True)
parser.add_argument("--build-tools", type=Path, required=True)
keys = parser.add_mutually_exclusive_group(required=True)
keys.add_argument("--debug-keystore", type=Path)
keys.add_argument("--keystore", type=Path, help="Release PKCS12, alias earth, password via PE_KEY_PASSWORD")
args = parser.parse_args()
if args.keystore and not os.environ.get("PE_KEY_PASSWORD"):
    parser.error("Set PE_KEY_PASSWORD for the release keystore")
if args.output.exists() or args.apk.resolve() == args.output.resolve():
    parser.error("Choose an unused output path")
# Godot 4.7.2/4.8 moves the themed icon to icon.xml, leaving the other
# compiled resource-table entry pointing to a missing file.
base = "res/mipmap-anydpi-v26/"
path = base + "themed_icon.xml"
signer = args.build_tools / "apksigner"
align = args.build_tools / "zipalign"
with tempfile.TemporaryDirectory() as tmp:
    source, aligned = [Path(tmp, filename) for filename in ("source.apk", "aligned.apk")]
    with zipfile.ZipFile(args.apk) as apk, zipfile.ZipFile(args.template) as template:
        if path in apk.namelist() or apk.read(base+"icon.xml") != template.read(path):
            raise SystemExit("Template mismatch or already complete. Check launcher resources.")
        with zipfile.ZipFile(source, "w") as output:
            for entry in apk.infolist():
                name = entry.filename
                if name.startswith("META-INF/") and name.endswith((".SF", ".RSA", ".DSA", ".MF")):
                    continue
                entry.extra = b""
                output.writestr(entry, apk.read(name))
            output.writestr(path, template.read(path))
    subprocess.run([align, "-P", "16", "4", source, aligned], check=True)
    subprocess.run([signer, "sign", "--ks", args.keystore or args.debug_keystore, "--ks-pass",
                    "env:PE_KEY_PASSWORD" if args.keystore else "env:PE_DEBUG_PASSWORD",
                    "--ks-key-alias", "earth" if args.keystore else "androiddebugkey",
                    "--v4-signing-enabled", "false", "--out", args.output, aligned],
                   env={**os.environ, "PE_DEBUG_PASSWORD": "android"}, check=True)
    subprocess.run([signer, "verify", "--verbose", args.output], check=True)
    subprocess.run([align, "-c", "-P", "16", "4", args.output], check=True)
    result = subprocess.run([args.build_tools/"aapt2", "dump", "badging", args.output],
                            check=True, text=True, capture_output=True)
    if result.stderr or "native-code: 'arm64-v8a'" not in result.stdout:
        raise SystemExit(result.stderr or "Unexpected architecture")
    if args.keystore:
        for value in ["name='co.lumineer.projectearth.p02'", "versionCode='7'", "versionName='0.6.0-p02'"]:
            if value not in result.stdout.splitlines()[0]:
                raise SystemExit("Unexpected package or version")
        if "application-debuggable" in result.stdout:
            raise SystemExit("Debug build rejected")
        permissions = [s for s in result.stdout.splitlines() if s.startswith("uses-permission")]
        if permissions != ["uses-permission: name='android.permission.INTERNET'"]:
            raise SystemExit("Unexpected Android permission list: " + repr(permissions))
        with zipfile.ZipFile(args.output) as signed:
            names = signed.namelist()
            if signed.testzip() is not None or len(names) != len(set(names)):
                raise SystemExit("APK integrity check failed")
            if signed.read("assets/sector/noida.json") != (Path(__file__).resolve().parents[1]/"sector/noida.json").read_bytes():
                raise SystemExit("Wrong offline district")
            if any(name.startswith(("assets/tests/", "assets/tools/", "assets/docs/"))
                   or name.endswith((".p12",".jks",".keystore",".pem")) for name in names):
                raise SystemExit("Non-player files inside APK")
            for scene in ["Aman", "Kavya", "Auto", "Ferry", "Solstice"]:
                if not any(name.startswith("assets/.godot/imported/" + scene + ".glb-") and name.endswith(".scn") for name in names):
                    raise SystemExit("Missing 3D scene: " + scene)
    print(result.stdout.splitlines()[0])
