# OpenCharge

A local-first macOS battery manager with a native dashboard, menu-bar controls, CLI and Shortcuts actions.

[Download development previews](https://github.com/shengjk/OpenCharge/releases) · [Using compiled packages](docs/DOWNLOADS.md) · [简体中文](README.zh-CN.md) · [Documentation](docs/README.md) · [Status](docs/STATUS.md) · [Contributing](CONTRIBUTING.md)

## Features

- Under Discharge to a Target, type a whole percentage or use the stepper. The preview follows the selected macOS or hardware reading. Only starting the session applies the shared daily limit. Stop Discharging enters Pause.
- Long-press a menu bar widget and add **Adapter and Power Use** to see the supply name, manufacturer, rating, sampled input, voltage, current limit and percentage of rated power.
- Charge limits, Sailing hysteresis, timed thermal protection, Top Up, discharge and resumable calibration policies.
- Separate idle and system/lid sleep protection, automatic discharge/calibration protection, recovery journals and optional foreground lid locking.
- Deferred discharge-exit recovery with retry, cancellation and explicit timeout choices.
- Recurring schedules, departure estimates, presets, decision history and JSON configuration backups.
- Configurable dashboard and menu-bar components, measured power flow and optional significant-energy app readings. Persisted Average/Instant runtime estimates use a separate display reader with focus-aware refresh.
- Hide the menu bar icon or Dock icon under Appearance. If you hide the last visible icon, the other one reappears. With only the Dock icon visible, ⌘3 opens the panel in a window and ⌘4 edits its widgets.
- In **Battery specifications** or **Adapter and power**, select **Show serial number** to inspect one component for 30 seconds. The value is selectable and clears when the window loses focus or the device changes. Missing identifiers are shown as unavailable. Serial numbers stay out of saved history, diagnostics and CLI output.
- On macOS 13+, open Settings → Shortcuts to filter actions by name or category and copy the title for the system action picker.
- Seventeen App Intents (including Discharge to a Target), ten App Shortcuts, CLI and an `opencharge://` URL scheme.
- English and Simplified Chinese interface resources, selected through macOS language preferences.
- Local history and explicit diagnostic exports; no account, analytics or cloud storage. Opt-in health, full-charge capacity and cycle statistics support 360-day queries; raw observations remain local until Clear History. Existing recent records are imported once on the next enabled recording. Periodic capacity and cycle records use independent daily channels capped at 3650 rows each. Select **Raw observations** to view older saved values; these are retained without inferring missing raw-sensor provenance. Periodic health uses current design capacity. A separate macOS Battery Health value reports the system's maximum-capacity assessment from a local, low-frequency read; it never controls charging. Statistics schema 2 requires version 0.3.90 or newer; older app versions cannot open this archive, while recent JSON history and CSV stay unchanged.
- Optional GitHub release checks and user-requested ZIP downloads with SHA-256 verification.

## Quick start

Current preview packages declare macOS 11 or later. Runtime behavior on macOS 11 and 12 remains unverified. Native Shortcuts require macOS 13 or later. Building requires Swift 5.9 or later and Apple's command-line developer tools on a compatible build host. Packaging native Shortcuts also requires Apple's App Intents metadata processor, normally supplied by Xcode.

```sh
git clone https://github.com/shengjk/OpenCharge.git
cd OpenCharge
bash Scripts/build-app.sh
open dist/OpenCharge.app
./dist/bin/chargectl status --json
```

New installations start in monitoring mode. Hardware control requires a separately installed privileged helper and explicit opt-in. Review the [setup guide](docs/HELPER-SETUP.md) before installing it. Keep only one charging controller active.

In **Hardware Service**, choose **Check Discharge Protection** to query the running helper without enabling control. Helpers through 0.3.107 cannot report the protection marker. An unconfirmed result leaves physical behavior unknown. After a helper update, run the check again.

## What works and what remains

Bounded tests on one Apple silicon Mac verified pausing and resuming charging, sustained active discharge, and automatic stop at a selected system battery percentage. A complete calibration cycle, MagSafe effects and sleep recovery still require hardware validation. Compatibility varies by Mac model and firmware. See [status and limitations](docs/STATUS.md) and the [hardware test record](docs/HARDWARE.md).

## Build and verify

```sh
bash Scripts/check.sh
bash Scripts/build-app.sh
# Optional arm64 + x86_64 package:
bash Scripts/build-universal.sh
```

The app, CLI and daemon are built together with SwiftPM. `dist/`, `dist-universal/` and build caches are ignored by Git. Local builds use ad-hoc signatures; they are not notarized releases. [Verification details](docs/TESTING.md).

## Repository layout

| Path | Purpose |
| --- | --- |
| `Sources/OpenCharge/` | Native application, model, views and system integrations |
| `Sources/ChargeCore/` | Pure policy, schedules, layouts, persistence and bounded IPC client |
| `Sources/ChargeHardware/` | Telemetry and fixed hardware operations |
| `Sources/ApplePowerConstants/` | Small C bridge to SDK constants |
| `Sources/chargectl/`, `Sources/charged/` | CLI and privileged service |
| `Tests/` | Core tests and isolated validation harnesses |
| `Scripts/` | Build, package, verification and explicit service installation |
| `docs/` | User guides, architecture, support status and license notices |

## Security and privacy

Battery data stays in `~/Library/Application Support/OpenCharge/`. Update preferences use local UserDefaults; explicitly downloaded ZIPs use the user cache. Update checks contact GitHub without battery readings or device identifiers and automatic checking is off by default. See [software updates](docs/UPDATES.md). The helper exposes fixed commands over a restricted local socket; it does not accept arbitrary SMC keys or shell commands. Charge and LED recovery use separate bounded same-boot ownership journals and remain best effort; physical crash recovery is unverified. Read [SECURITY.md](SECURITY.md) for boundaries and reporting.

## License

MIT. Third-party notices and protocol references are retained in [docs/licenses/Hardware-MIT.txt](docs/licenses/Hardware-MIT.txt) and [hardware documentation](docs/HARDWARE.md).

Measured system load and DC input prefer fixed read-only SMC sensors when supported. The dashboard and telemetry JSON identify each source; IORegistry fallback values remain separate. Older history is not assigned a sensor source retrospectively. Battery current/voltage and adapter ratings retain their existing sources.
