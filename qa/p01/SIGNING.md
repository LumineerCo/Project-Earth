# Android signing and continuity

**P01 · LumineerCo · 21 December 2026**

## What each build can open

| App ID | Build | Custody and consequence |
|---|---|---|
| co.lumineer.projectearth.noida | Published 0.4.1-alpha · code 5 | Published one-time QA signer. No reusable private key was supplied. Retain the original installation. |
| co.lumineer.projectearth.p01 | P01 test · code 6 | Independent ARM64 installation with a one-time QA signer. Use Backups before changing installations. |
| co.lumineer.projectearth.p01drill | Two disposable x86_64 emulator probes · codes 5 and 6 | A temporary key signs both versions. A second temporary key supplies the rejection test. No public downloads. |

Android verifies package and signing continuity before allowing an ordinary update. The application ID and compatible signing identity must match, and routine releases should increase the version code. A certificate fingerprint only identifies the signer. It cannot sign another APK. See [Android app signing](https://developer.android.com/studio/publish/app-signing) and [Android update behavior](https://developer.android.com/google/play/app-updates).

The public certificate SHA-256 for 0.4.1 is `ef8c08e2f87e2d27883585c3d27d91effcfb756802d90f69270e8e3e36c70eb4`. Its workflow creates a temporary PKCS12 file if no managed signer is configured. The build script removes that temporary directory on exit. Access to the corresponding key has not been established. Do not assume a newly generated key can update that installation.

## This test build

- Filename `Project-Earth-P01-arm64.apk`, 67,632,815 bytes. ARM64 only. Minimum API 24, target 36. Internet access is the only requested permission.
- File SHA-256 `af4aa70cdefd5810c6bd129bff3c252345bc3b5e1d572b8d2c97746e121f19f7`
- Signer certificate SHA-256 `17fccb801a4fc3b74c11fa587092a2a684c9bc8f676aa05102e070fc2d987dd5`
- The artifact passed signature v2/v3, single-signer, ZIP integrity, 16 KiB alignment, asset, ARM64 and manifest checks. The APK is non-debuggable. A rebuild with an ephemeral signer produces different fingerprints.
- There is no production signing key in this repository. No release workflow was changed. Do not promote this test signer to a release identity.

## Repeat the disposable update test

Use an empty x86_64 Android emulator, SDK build tools 36.0.0, platform tools, Java 21 and the pinned Godot editor and templates. Set ANDROID_HOME, JAVA_HOME and GODOT to absolute paths. Leave the real player installation alone. The separate [drill helper](upgrade_drill.py) prepares two working directories, builds temporary packages and uses an isolated, named emulator. A previously installed drill package stops this helper.

```sh
python3 qa/p01/upgrade_drill.py --serial emulator-5576 \
  --p00 /path/to/frozen-reference --fixtures /path/to/rendered
```

1. Use the frozen 6a9879a checkout for the predecessor. Verify the P00 island taxi and Noida market samples. Embed the two synthetic files in the predecessor probe only. The successor receives no seed data.
2. Sign the predecessor and successor with the same disposable key. Sign another copy of the successor with a second key. Verify all three packages. This is a persistence test using the real Godot save systems and a minimal [probe scene](AndroidProbe.gd).
3. Install the predecessor. Write and reopen both journeys. Stop the process. Attempt an update with the other signer. Require Android to reject that update.
4. Install the matching-signer successor over the predecessor without uninstalling. Load both slot files, migrate to version 5, save again, reopen them and check the taxi step, Noida chapter and both cash balances.
5. Preserve redacted results. Remove the disposable environment and keys. Never use these keys to sign a player release.

### Observed trial · 21 December 2026

| Operation | Result |
|---|---|
| Android 9, API 28, x86_64, predecessor code 5 | Version 4 opened islands taxi step 1 with 275 credits and Noida chapter 1 with 620. Both saved and reloaded. |
| Higher version with unrelated signer | Android reported INSTALL_FAILED_UPDATE_INCOMPATIBLE. |
| Higher version code 6 with matching signer | Android installed the update without an uninstall. The new process loaded, migrated, saved and reopened both slots at version 5. Balances, taxi step and chapter matched. |

The trial used an isolated script for packaging and ADB commands. The Python helper consolidates those steps for repeat runs. Its command-line interface was checked separately. The first test fixture loading attempt failed in the bundled asset reader. The successful run embedded the two checked test records directly in the predecessor script. The player APK contains neither the script nor the records. Temporary test keys were removed after the trial.

## Before a production update

1. Name a release owner and recovery custodian. Provision an access-controlled signing service or managed signing key for a durable app identity. Keep encrypted recovery copies separately and run a documented recovery rehearsal.
2. Pin the approved app ID, signer fingerprint, next version code and official distribution channel. Store signing material outside version control and artifacts. The existing local script supports a protected keystore path and password supplied by the build environment.
3. Fail the release if the managed identity is missing or the printed certificate differs from the approved identity. The local test builder permits ephemeral signing. A separate production gate must enforce this rule before distribution.
4. Run the two-slot upgrade test with distribution-equivalent signing. Repeat on physical ARM64 devices, including a storage-constrained device. Verify export to a real document provider and restore into a second test installation. Confirm the wrong signer is refused.
5. If any check fails, stop promotion. Keep prior installations and exported saves intact. Publish a compatible correcting version after review. Never suggest clearing app data as a recovery method.
