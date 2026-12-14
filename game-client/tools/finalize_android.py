"""Finalize the ARM64 debug build with both compiled launcher resource paths."""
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
parser.add_argument("--debug-keystore", type=Path, required=True)
args = parser.parse_args()
if args.output.exists() or args.apk.resolve() == args.output.resolve():
    parser.error("Choose an unused output path")
# Godot 4.7.2 moves the themed icon to icon.xml, leaving the other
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
    subprocess.run([signer, "sign", "--ks", args.debug_keystore, "--ks-pass",
                    "env:PE_DEBUG_PASSWORD", "--ks-key-alias", "androiddebugkey",
                    "--v4-signing-enabled", "false", "--out", args.output, aligned],
                   env={**os.environ, "PE_DEBUG_PASSWORD": "android"}, check=True)
    subprocess.run([signer, "verify", "--verbose", args.output], check=True)
    subprocess.run([align, "-c", "-P", "16", "4", args.output], check=True)
    result = subprocess.run([args.build_tools/"aapt2", "dump", "badging", args.output],
                            check=True, text=True, capture_output=True)
    if result.stderr or "native-code: 'arm64-v8a'" not in result.stdout:
        raise SystemExit(result.stderr or "Unexpected architecture")
    print(result.stdout.splitlines()[0])
