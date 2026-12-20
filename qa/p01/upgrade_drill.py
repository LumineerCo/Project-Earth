"""Exercise two isolated Godot saves on a fresh, disposable x86_64 Android emulator."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import tempfile
import time

HERE = Path(__file__).resolve().parent
PACKAGE = "co.lumineer.projectearth.p01drill"


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def build(root, project, version, fixtures, env, nonce):
    target = root / str(version) / "game-client"
    shutil.copytree(project / "game-client", target,
                    ignore=shutil.ignore_patterns(".godot", "exports", "export_credentials.cfg", "__pycache__"))
    script = (HERE / "AndroidProbe.gd").read_text().replace("P01_ANDROID_", nonce)
    if version == 4:
        manifest = {row["file"]: row for row in json.loads((fixtures / "fixtures.json").read_text())}
        for token, name in [("__TAXI__", "islands-taxi.json"), ("__MARKET__", "noida-market.json")]:
            data = (fixtures / name).read_bytes()
            require(hashlib.sha256(data).hexdigest() == manifest[name]["sha256"], "Fixture mismatch")
            script = script.replace(token, base64.b64encode(data).decode("ascii"))
    (target / "AndroidProbe.gd").write_text(script)
    (target / "AndroidProbe.tscn").write_text(
        '[gd_scene format=3]\n[ext_resource path="res://AndroidProbe.gd" type="Script" id="1"]\n'
        '[node name="AndroidProbe" type="Node"]\nscript = ExtResource("1")\n')
    config = target / "project.godot"
    config.write_text(config.read_text().replace("res://scenes/boot/Boot.tscn", "res://AndroidProbe.tscn"))
    for name in ("export_presets.cfg", "tools/finalize_android.py"):
        file = target / name
        text = re.sub(r"co\.lumineer\.projectearth\.(noida|p01)\b", PACKAGE, file.read_text())
        if name.endswith(".cfg"):
            text = text.replace("arm64-v8a=true", "arm64-v8a=false").replace("x86_64=false", "x86_64=true")
        else:
            text = text.replace("arm64-v8a", "x86_64")
        require(PACKAGE in text, "Unexpected package settings")
        file.write_text(text)
    result = root / f"drill{version}.apk"
    subprocess.run([env["GODOT"], "--headless", "--import"], cwd=target, env=env, check=True, timeout=300)
    subprocess.run(["bash", "tools/build_android_alpha.sh", result], cwd=target, env=env, check=True, timeout=480)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--p00", required=True, type=Path, help="frozen reference checkout")
    parser.add_argument("--fixtures", required=True, type=Path, help="P00 rendered evidence directory")
    parser.add_argument("--serial", required=True, help="disposable emulator only")
    args = parser.parse_args()
    require(re.fullmatch(r"emulator-[0-9]+", args.serial), "Use a disposable emulator.")
    sdk = Path(os.environ["ANDROID_HOME"]).resolve()
    engine = Path(os.environ["GODOT"]).resolve()
    signer = sdk / "build-tools/36.0.0/apksigner"
    adb = [sdk / "platform-tools/adb", "-s", args.serial]

    def device(*cmd, check=True):
        return subprocess.run([*adb, *cmd], text=True, capture_output=True, check=check, timeout=360)

    require(device("shell", "getprop", "ro.kernel.qemu").stdout.strip() == "1", "Expected emulator")
    require(device("shell", "getprop", "ro.product.cpu.abi").stdout.strip() == "x86_64", "Expected x86_64")
    require("package:" not in device("shell", "pm", "path", PACKAGE, check=False).stdout,
            "Start a clean emulator. Existing drill package left alone.")
    require(subprocess.check_output([engine, "--version"], text=True).strip() == "4.7.2.stable.official.ed1daf0bf",
            "Use the frozen Godot 4.7.2 editor")
    nonce = "P01_" + secrets.token_hex(5) + "_"

    def probe(version):
        component = device("shell", "cmd", "package", "resolve-activity", "--brief", PACKAGE).stdout.splitlines()[-1]
        require(component.startswith(PACKAGE + "/"), "Unexpected launcher")
        device("shell", "am", "start", "-n", component)
        until = time.monotonic() + 300
        while time.monotonic() < until:
            output = device("logcat", "-d", "-s", "godot:I").stdout
            rows = [line.split(nonce, 1)[1] for line in output.splitlines() if nonce in line]
            require(not any("FAIL" in row for row in rows), "Godot save probe failed")
            if f"PASS v{version}" in rows:
                for slot, cash in enumerate([275, 620]):
                    require(any(row.startswith(f"SLOT {slot} credits={cash} version={version}") for row in rows),
                            "Missing campaign result")
                print(f"Android save probe passed for v{version}, both campaigns")
                device("shell", "am", "force-stop", PACKAGE)
                return
            time.sleep(3)
        raise SystemExit("Timed out waiting for Godot")

    with tempfile.TemporaryDirectory(prefix="earth-drill-") as folder:
        root = Path(folder)
        env = dict(os.environ, GODOT=str(engine), PE_KEY_PASSWORD=secrets.token_hex(24),
                   PE_KEYSTORE=str(root / "alpha.p12"), XDG_CONFIG_HOME=str(root / "config"))
        for key in ["alpha", "other"]:
            subprocess.run(["keytool", "-genkeypair", "-storetype", "PKCS12", "-keystore", root / (key+".p12"),
                            "-storepass:env", "PE_KEY_PASSWORD", "-keypass:env", "PE_KEY_PASSWORD",
                            "-alias", "earth", "-dname", "CN=P01 Disposable " + key, "-validity", "30",
                            "-keyalg", "RSA", "-keysize", "2048", "-noprompt"], env=env, check=True)
        previous = build(root, args.p00.resolve(), 4, args.fixtures, env, nonce)
        current = build(root, HERE.parents[1], 5, args.fixtures, env, nonce)
        wrong = root / "other.apk"
        subprocess.run([signer, "sign", "--ks", root / "other.p12", "--ks-key-alias", "earth",
                        "--ks-pass", "env:PE_KEY_PASSWORD", "--v4-signing-enabled", "false",
                        "--out", wrong, current], env=env, check=True)
        subprocess.run([signer, "verify", wrong], check=True)
        device("install", "--no-streaming", previous)
        probe(4)
        negative = device("install", "-r", "--no-streaming", wrong, check=False)
        require(negative.returncode and "INSTALL_FAILED_UPDATE_INCOMPATIBLE" in negative.stdout+negative.stderr,
                "Expected an incompatible signing certificate")
        print("Android rejected the other signer")
        device("install", "-r", "--no-streaming", current)
        probe(5)


if __name__ == "__main__":
    main()
