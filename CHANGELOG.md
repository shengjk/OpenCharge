# Changelog

## Unreleased

## 0.3.112

- Browse the localized action catalog in Settings on macOS 13 and later. Filter by category or action name, copy a title and open Shortcuts. Read-only queries are grouped separately from actions that change settings.

## 0.3.111

- Add a parameterized Discharge to a Target action and `chargectl discharge-to 70 --confirm`. The dashboard, Shortcuts and CLI share target validation. Automation rechecks opt-in and policy after reading telemetry before saving the new daily limit and manual mode together.

## 0.3.110

- Type a whole percentage directly in the manual discharge card or adjust it with the stepper. Preview the selected battery source and remaining percentage points before starting. The app still checks the live reading when starting.
- Keep Stop Discharging available during a manual session even when automatic discharge is enabled mid-session.

## 0.3.109

- Restore standalone service registration preflight compilation on the macOS 11 deployment target. Verify the discharge handoff marker independently of the hardware module and reject unknown control pairs. Test the parser against the controller's simulated profiles.

## 0.3.108

- Add a read-only Check Discharge Protection button under Hardware Service. The running helper reports support for the owned-key check. Older helpers including 0.3.107 do not advertise the marker, so their status is unconfirmed.
- Distinguish pending recovery, unavailable controls and failed connections. Checking does not enable hardware control or change charge settings.

## 0.3.107

- Reject a charge command if a changed hardware profile leaves previously controlled keys outside the write plan. This prevents reporting a successful discharge stop when the original input control is missing. Recovery records remain available for retry.
- Update the installed helper to receive this fix. Simulated tests cover missing keys and fallback selection. Physical target crossing remains unverified.

## 0.3.106

- Clear cached adapter identity, rating, measured input and input source from the dashboard when the connection drops. Hide the serial number control until the adapter reconnects. System load and historical averages remain visible.

## 0.3.105

- Add an optional Adapter and Power Use widget to the menu bar and its preview. Existing layouts retain their order. Disconnected supplies show dashes to prevent stale readings.

## 0.3.104

- Show the reported adapter voltage, current limit and measured input as a share of the adapter rating in the dashboard. Missing readings display a dash. Values above 100% remain visible.

## 0.3.103

- Display at most 60 minutes when the full-charge hold starts or resumes during calibration. The transition to the daily charge limit still occurs after the one-hour guard expires.

## 0.3.102

- Reveal the battery or connected power adapter serial number on demand on the dashboard. Each value hides automatically after 30 seconds or when the dashboard loses focus. These identifiers stay out of ordinary readings, history, diagnostic exports and CLI output.

## 0.3.101

- Show or hide the menu bar item independently of its display style. Hiding the last visible icon restores the other one. When the menu bar item is hidden, Command-3 and Command-4 open the standalone panel and its editor.

## 0.3.100

- Fix a quit-window crash while waiting for power recovery after active discharge. Long recovery messages scroll while the action buttons stay visible.

## 0.3.99

- Localize the Battery Temperature and Charge Limit shortcut titles in English and Simplified Chinese.
- Restore standalone test coverage for battery health, helper commands, and helper registration preflight.

## 0.3.98

- Run the current scheduled occurrence on time even when older occurrences were missed and catch-up is disabled. Record the correct scheduled time in history.

## 0.3.97

- Explain the behavior of macOS's system-native Charge Limit in the read-only System Charging Status panel: on supported Apple-silicon Macs it can be set from 80% to 100%, and macOS can occasionally charge to 100% to keep its state-of-charge estimate accurate.
- Add English and Simplified Chinese native-bundle regression coverage. The panel remains informational only and does not read or change the system Charge Limit, install a helper, or operate charge hardware.

## 0.3.96

- Publish the existing read-only Battery Temperature and Charge Limit App Intents as discoverable App Shortcuts, matching the other query shortcuts. These shortcuts only return the current reading or saved limit; they do not enable charge control or change a system power mode.
- Add English and Simplified Chinese invocation phrases, with native bundle regression coverage for both languages. The change does not install a helper or operate charge hardware.

## 0.3.95

- Add a separate daily long-term trend for the system-reported macOS Battery Health maximum capacity. It is available in History after a completed local report and remains distinct from the raw capacity/design-capacity ratio.
- Upgrade statistics storage transactionally to schema 3. Existing schema-2 channel rows and IDs are retained while the independent system-health channel is added; unavailable or fractional values are not invented or rounded into an archive record.
- Verify the independent channel, schema-two migration, row identity, unavailable values, chart empty state and native layouts with isolated fixtures. This release does not install a helper or operate charge hardware.

## 0.3.94

- Bound the background macOS Battery Health report command to ten seconds. A stuck local system-report process is terminated and leaves the previous cached health value unchanged; telemetry and charging policy never wait for it.
- Add isolated regression coverage for cache cadence and failed-refresh retention, plus command-timeout termination. The command remains local and read-only; no helper deployment or actuator tests are included.

## 0.3.93

- Add a separate macOS Battery Health reading for the system-reported maximum capacity and condition. It remains distinct from the raw full-charge-capacity/design-capacity ratio and is never used by charging policy.
- Read the structured local System Profiler result in a background cache no more than once every six hours. Telemetry refreshes return only the last completed value, and a missing or failed read stays unknown.
- Show the value as an optional dashboard specification and in the battery details. The telemetry JSON remains backward compatible; English and Simplified Chinese resources cover the added labels.
- Verify structured parsing, invalid inputs, source separation and legacy JSON decoding with isolated fixture tests; no helper deployment or actuator tests are included.

## 0.3.92

- Adapt battery-specification columns to the available width so percentage labels and values remain readable in narrow windows.

- Prefer the read-only SMC BRSC value for hardware percentage. Decode exact ui8/ui16 payloads with the observed integer-reader normalization; preserve OS percentage and the independent raw-capacity ratio.
- Identify the selected hardware-percentage source in telemetry JSON, new recent history and the dashboard. Preserve the capacity-ratio fallback if BRSC is missing, malformed or unavailable; older JSON keeps unknown provenance.
- Feed the shared selected value into the app, CLI, automation and policy pipeline when hardware percentage is enabled. The ordinary OS-percentage mode is unchanged. Validate boundary values, missing sensors, JSON compatibility and policy selection with isolated fixtures; no helper deployment or actuator tests are included.
- Battery-power integer byte-order/model binding, independent minute/monthly statistics, separate OS-health acquisition and broader physical/older-system parity remain in progress.

## 0.3.91

- Read fixed SMC system-load and DC-input sensors through one read-only connection. Decode PSTR using its Float or sp78 metadata and calculate input power from Float VD0R volts × ID0R amps; reject unsupported layouts, nonfinite values and implausible readings independently.
- Retain IORegistry power as an explicit fallback when a sensor or connection is unavailable. Preserve the alternate registry values and record per-metric sources in telemetry JSON and new recent history. Show current sources in the dashboard and Instant power view; older saved values keep unknown provenance.
- Preserve signed registry battery power and adapter ratings. No helper deployment or hardware-control changes. Fixed-key acquisition, partial failures, zero readings, source coding and legacy decoding are verified with injected fixtures; model-wide physical equivalence and independent minute/monthly statistics remain in progress.

## 0.3.90

- Record raw full-charge capacity and cycle counts in independent daily channels with anchored time grids, repeated-value admission and a 3650-row limit per channel. Reuse the oldest row at capacity; preserve actual observation times and process-lifetime anchors.
- Add Periodic records and Raw observations to long-term charts. Periodic health normalizes saved raw capacity by current design capacity; raw observations retain the original recorded health and fallback capacities. Missing raw readings are never inferred from legacy data.
- Upgrade statistics storage transactionally to schema 2 while preserving existing observations. Clear both record sets atomically. Older releases cannot open schema 2; recent JSON history and CSV remain unchanged.
- Verify grid equality, clock rollback, restart anchors, bounded rows, failed-write cache rollback, migration provenance and asynchronous source selection with isolated fixtures. Minute/monthly channel migration, separate OS-reported health acquisition and broader physical parity remain in progress.

## 0.3.89

- Acquire automatic battery telemetry every two seconds on a serial background worker and feed accepted samples into the production policy pipeline, independently of dashboard focus. Keep initial and explicit manual refreshes fresh and synchronous.
- Coalesce timer ticks during slow reads. Reject results invalidated by configuration changes, manual refreshes, sleep, settings reset or quit; suspend sampling during sleep and resume after wake or a safely cancelled quit.
- Verify real model integration, error recovery and lifecycle transitions with injected providers and timers. Preserve the existing minute-based history admission; per-channel recording migration and physical hardware parity remain in progress.

## 0.3.88

- Capture the power graph query time independently of the sensor timestamp. Delayed, future-dated and unavailable sensor readings no longer move the selected history window or hide otherwise valid recorded observations.
- Advance the query clock only when an active display request is accepted, including read failures. Freeze it while inactive and reject clock changes from cancelled or outdated replies; keep a stable initial time before the first request completes.
- Verify window ageing, clock rollback, stale sensor dates, failed reads, focus suspension and asynchronous cancellation with injected clocks and readers. The separate global telemetry acquisition and per-channel recording migration remain in progress.

## 0.3.87

- Calculate the power graph, its mean and Average runtime only from recorded observations. Display refreshes no longer insert an unrecorded point or replace a recorded value at the same timestamp; Instant power and runtime continue to use live telemetry.
- Keep empty recorded windows unavailable even when a live reading exists. Preserve recorded gaps and retain a recorded mean when the current power sensor is unavailable.
- Verify live-only windows, equal timestamps, missing values, plateau projection and independent Average/Instant runtime using isolated fixtures. Logger cadence, broader physical parity and older-system runtime remain in progress.

## 0.3.86

- Add persisted Average and Instant runtime calculation, with a saved 5/15/30-minute graph window. Keep Average and 15 minutes as defaults; settings reset reloads these defaults along with the other app preferences.
- Use the selected window's record mean in Average mode and the current system load in Instant mode. Show the selected power and runtime together while preserving the graph, mean and system-reported runtime.
- Refresh display telemetry independently of charging control: every 10 seconds for Average or 2 seconds for Instant. Follow the dashboard's focus/background policy, stop when the widget disappears, reject stale results and cancelled queued reads, and report read failures without changing charge configuration or history.
- Validate persistence, reset, selected runtime, timer replacement, pause/re-entry, errors, stale work and cleanup with injected readers. Exercise actual SwiftUI view lifecycle callbacks in private offscreen previews. Physical control and older-system runtime remain unverified.

## 0.3.85

- Share query-time change and endpoint selection across power, temperature, capacity, cycles and both charge-trend renderers. Apply strict minimum intervals of 0 seconds for power, 10 seconds for statistics and 180 seconds for charge/limit records, with the previous plateau endpoint and final-record rules.
- Project charge and recorded-limit series independently, excluding observations newer than the captured query time after a clock rollback. Use the projected primary dates for the displayed time range and nearest-record inspection; show a marker for a single visible charge timestamp.
- Preserve every stored observation, CSV export and the complete legacy accessibility history. Keep explicit missing-value breaks and unavailable empty queries; no synthetic zero observation is created.
- Verify interval equality, short dense windows, plateau changes, duplicate timestamps, final duplicate records and archive compaction equivalence, alongside dashboard and native geometry checks. Persisted average/instant mode selection, logger cadence and physical parity remain in progress.

## 0.3.84

- Use straight charge-trend segments and stepped recorded-limit changes on native and legacy charts. Show the last 24 hours in the overview; retain fixed percentage bounds and use observed statistic bounds with upper headroom.
- Add opt-in local SQLite history for battery health, full-charge capacity and cycle counts, with queries through 360 days. Import existing recent observations once when recording next runs; retain raw observations until Clear History. No past observations are invented.
- Read long-term graphs in the background, discard outdated responses and preserve focus snapshots. Keep archive write failures separate from charging recovery; expose read failures with Retry. Clear History removes both recent and long-term records.
- Verify migration rollback, restart reads, clock changes, missing values, query boundaries, paired clearing, failure isolation and actual legacy path geometry with isolated fixtures. Physical control, full query-sampling fidelity and older-system runtime remain unverified.

## 0.3.83

- Add nearest-record inspection to temperature, health, full-charge capacity and cycle-count graphs, plus native and legacy charge trends. Show the stored date, time and value, plus the recorded charge limit when available.
- Share the power graph's marker and callout implementation across these views. Use actual plot coordinates, preserve earlier ties and duplicate-date ordering, and keep overlays out of the accessibility tree.
- Fit statistic graph dates to the first and last available records in the selected window. Give native charge trends the same ordered samples and explicit date domain as the legacy plot. Preserve existing trend accessibility and charging/history behavior.
- Verify display-space selection, secondary values and a correctly sized pointer surface on every graph, with isolated native fixtures and bilingual offscreen previews. Exact interpolation defaults and broader live interaction remain in progress.

## 0.3.82

- Use the same query records for the power plot, its vertical range, horizontal date range and average. Display isolated records and retain real telemetry gaps without breaking continuously observed plateaus.
- Add power-graph inspection on macOS 11+: show the nearest stored value, timestamp and window average with a snapped marker. Equal-distance and duplicate-date selections retain the earlier record.
- Keep charge policies, persisted history, runtime calculations and time-coverage measurements unchanged. Validate selection, gap handling and native pointer callbacks with isolated fixtures; broader graph rendering and runtime parity remain in progress.

## 0.3.81

- Calculate average power and its runtime estimate from change/endpoint query records, including the final-record rule, rather than counting every observation equally.
- Use the selected record dates for the dashed average line. Keep original history, stale-gap rendering and elapsed-time coverage independent.
- Keep unavailable averages unknown when there are no valid observations. Add regression fixtures for repeated values, plateau ends, changing values, singleton/empty data and runtime estimates.

## 0.3.80

- Add `chargectl power-mode status` and explicit `automatic|low|high [battery|ac] --confirm` actions through the existing tri-state helper protocol.
- Keep status local and read-only; reject malformed arguments before contacting the helper, and validate the returned preferences for every requested source.
- Preserve source capability checks, persistent preference recovery and existing Low Power Mode commands. No helper deployment or live power-mode changes are performed by the release workflow.

## 0.3.79

- Show the system’s current optimized-charging engagement in Charge Control and the setup wizard, with separate engaged, not-engaged and unavailable states.
- Show a waiting state for readings older than 30 seconds or invalid timestamps.
- Decode the optional IOPS engagement field without inferring the saved system setting or treating a generic charging hold as optimized charging.
- Keep charging policies and system settings intact; expose the optional telemetry field in JSON and preserve older telemetry decoding.

## 0.3.78

- Add a dashed average line to the power graph over the actual valid-sample date range, with a legend and an accessible average value.
- Scale the power graph to its data range with upper headroom; use a nonzero range for flat or empty data.
- Show power values to two decimal places and runtime as whole hours/minutes, including estimates longer than 24 hours.

## 0.3.77

- Estimate runtime with known model-specific nominal battery voltage before falling back to system design or measured terminal voltage. Keep estimation data separate from hardware-control capabilities.
- Calculate the power card’s selected-window average from valid samples; report time coverage separately and retain stale-gap handling in the graph.
- Preserve legacy telemetry decoding and expose the optional model nominal voltage separately from measured/design voltage.

## 0.3.76

- Hide manual discharge buttons and the manual target editor while automatic discharge is enabled; show the active shared target and stopping instructions in charge control.
- Keep the automatic-discharge toggle available and preserve charging settings when switching the visible controls.

## 0.3.75

- Add four Shortcuts actions to enable or disable Low Power Mode and High Power Mode. Off actions preserve the other mode. Require the existing system-actions permission, recheck it before writes, and validate readback before reporting success.

## 0.3.74

- Support Automatic, Low Power and High Power modes when the system reports tri-state capability. Settings and the popover share per-source controls. Preserve complete modes during recovery and keep the legacy Low Power Mode helper interface.

## 0.3.73

- Add a Low Power Mode popover widget with per-source controls and a compact style that appears only while the mode is active. Validate helper readback before saving a requested mode.

## 0.3.72

- Add dashboard temperature, capacity health and cycle-count graphs. Battery History also offers measured full-charge capacity, with one-hour, 24-hour and seven-day windows and gaps for unavailable readings.

## 0.3.71

- Add a dashboard power consumption graph with 5-, 15- and 30-minute windows, data coverage, and battery runtime estimates for current and average system load.

## 0.3.70

- Add Keep Awake with presets, a custom timer, and an untimed option. Configure the battery floor, whether to stop on battery power, and whether the display can sleep.

## 0.3.69

- Add a dashboard calibration card with start, stop and recovery controls, phase progress, hold countdown and last completion. Show a compact card automatically in the popover while calibration is active or awaiting recovery, and identify when calibration is waiting for power.

## 0.3.68

- Apply scheduled mode changes in order and clear obsolete calibration checkpoints when leaving calibration. Duplicate scheduled calibrations preserve active or interrupted runs, and offline occurrences report that they are waiting for power.

## 0.3.67

- Offer to resume or cancel an interrupted calibration at startup, with an option to remember the decision. Change the default in Charge Control. Restoring hardware control on resume requires the existing opt-in, available adapter and compatible helper.

## 0.3.66

- Delay new closed-lid calibration discharge during the first 30 seconds after startup and for 15 seconds after an observed adapter reconnection. An acknowledged input cutoff does not start a new reconnect window.

## 0.3.65

- Show the remaining time in Charge Control during the calibration full-charge hold and follow the whole-second hold boundary. If a saved hold has a missing or future start time, re-establish a timed hold after a full reading.
- Use the macOS battery percentage to recognize full charge during calibration, including when hardware percentage is selected for the discharge boundaries.

## 0.3.64

- Use whole percentages at the two calibration discharge boundaries. Start refilling as soon as the reading reaches the 10% band, and finish when the reading reaches the daily target band. The refilling decision reports a 100% target from its first sample.

## 0.3.63

- Keep the selected target throughout manual discharge if a departure charging plan is enabled mid-session. The plan can apply after discharge completes and automatic mode resumes.

## 0.3.62

- Keep an acknowledged input-cut session active when the raw external-connected bit becomes false. That bit can drop because of the app's own discharge action, so it must not alone complete manual discharge or release required sleep protection.
- Use the same connection projection for policy, sleep planning and MagSafe state. Document that the raw field is not independent proof of cable presence; explicit Stop, target/reserve completion and recovery remain available.
- Add regressions from a bounded 0.3.60 real-device attempt that returned to Automatic at 80% instead of reaching its 79% target. The attempt was stopped and original settings restored. The new fix has isolated coverage; physical target completion and unplug/replug behavior remain unverified.

## 0.3.61

- Persist the native legacy-helper removal stage before file deletion. Reopening the app retains the explicit retry route after interrupted deletion or job removal; startup never authorizes or performs removal automatically.
- Require a fresh authorization for unfinished job removal. Recheck fixed file absence after a lost deletion reply; retain corrupt/unsupported records and failed final clearance for explicit recovery.
- Cover record storage failures, reconstruction, lost replies, corruption, symlinks and completed-job retries with isolated files and injected privileged operations. Actual signed service removal remains unverified.

## 0.3.60

- Keep the daily discharge target authoritative when starting from the menu-bar popup, mode picker, CLI, Shortcuts or a scheduled discharge: disable the existing departure charging plan instead of silently using its higher target. Show the plan cancellation in popup help before starting.
- Add regressions for the conflicting departure plan through production policy, GUI model, both discharge intents and the CLI. Tests use isolated settings, fake telemetry and injected refresh; no physical discharge is performed.

## 0.3.59

- Add a dedicated Discharge to a Target card in Charge Control, with a staged 20–100% target, explicit start/stop buttons and the automatic-discharge setting in the same area. The popup button now shows its target percentage.
- Apply the target and manual mode together only after a successful save. The target is shared with the daily charge limit; an active departure plan is cleared when starting, with an explanation in the card.
- Validate fresh power-source and selected battery-percentage readings, reserve, active/interrupted calibration, administrator lock and hardware opt-in before accepting a request. Rejected or failed saves do not change policy or trigger refresh.
- Cover target completion, stopping to paused mode, staged view mounting and rejection/recovery paths with isolated files and injected refresh. Physical discharge remains unverified.

## 0.3.58

- Add capability-negotiated ordinary exit preparation and explicit confirmation. Pending exits keep the awake watchdog; confirmed exits can preserve inhibition across graceful service termination while retaining the original-value recovery journal.
- Retire any previous numeric-exit receipt after ordinary exit preparation acquires the backend, preventing a stale numeric acknowledgement from clearing the ordinary lease.
- Keep ordinary cancellation recoverable after an ambiguous final reply, independently clean LED/sleep ownership, and restore captured charge values on the next same-boot service startup.
- Cover app negotiation, repeated requests, cancellation, cleanup failures and production fixed-key journal recovery with injected actuators on both executable architectures. Physical service-exit and powered-off effects remain unverified.

## 0.3.57

- Clear saved calibration and temporary pause state for dedicated Top Up, Discharge and Calibration Shortcuts, using the same explicit mode transition as the mode-setting action.
- Apply the same reset when a valid charge-limit Shortcut selects automatic mode; changing a limit during active calibration remains rejected.
- Add actual App Intent regressions and production-model reload coverage with isolated configuration and hardware control disabled.

## 0.3.56

- Keep periodic model refresh active in native modal panels and event-tracking loops. Invoke it directly on the main run loop so the UI does not postpone the policy and helper-lease refresh.
- Stage charge-limit slider changes until editing ends, and reject stale GUI limit commits during calibration or unfinished settings reset.
- Add isolated native run-loop coverage and commit-admission regressions. Record a separately authorized one-host physical allow/inhibit/allow follow-up, with driver timestamps newer than each first acknowledgement.

## 0.3.55

- Clear saved calibration checkpoints and pause-at-current state when an explicit CLI mode or profile request replaces a calibration run. Starting calibration from the CLI now starts a fresh run instead of reusing an old phase.
- Share this automation transition with the mode-setting App Intent. Keep saved-run continuation as the separate in-app Resume action and retain calibration history, limits and recovery obligations.
- Add an isolated CLI regression, configuration checks and actual Intent/production-model reload coverage.

## 0.3.54

- Add normal Quit actions to the significant-energy application lists in the dashboard and menu popover. Check the current user, application identifier and kernel process start time before sending a request; omit actions for background processes and OpenCharge itself.
- Distinguish a successfully sent request from an observed exit, preserve application cancellation/save handling and suppress duplicate pending requests until refreshed. Include English and Simplified Chinese statuses.
- Add isolated admission checks and opt-in native tests using disposable applications that accept or cancel normal quit requests.

## 0.3.53

- Show a one-time informational notice after a manual charge-limit commit at 75% or lower. Remember it across app launches and clear it with the scoped settings reset. The notice does not change the charge policy or perform an additional hardware action.
- Include English and Simplified Chinese alert text and isolated regressions for the threshold, acknowledgement, GUI lock and calibration/quit admission.

## 0.3.52

- Reject direct URL and CLI charge-limit changes during calibration, matching the existing UI and Shortcuts rule. Preserve calibration state and saved configuration on rejection.
- Pause URL mutations during quit preparation and unfinished settings reset. Keep valid automation available independently of the GUI administrator restriction.

## 0.3.51

- Keep signed-update background checks disabled when the user opts out, including channel edits and an already queued SDK cycle. Avoid redundant preference writes and channel-triggered resets while checks are off; recheck consent at background admission using live SDK preference changes.
- Preserve manual checks, explicit automatic-check opt-in and prepared-installer state when an unwanted new check is rejected. Add real SDK loopback regressions on arm64 and x86_64; no test archive is downloaded or installed.

## 0.3.50

- Add a helper-side prepared numeric exit extension with canonical transaction identities, retained recovery journal/lease, explicit matching commit, idempotent acknowledgement retry and stale-session rejection. Connect preparation to the application quit flow and commit only after the final exit decision. Cancellation before commit restores captured values. A lost commit reply offers same-transaction confirmation retry or explicit unconfirmed exit without claiming rollback.
- Require the matching cancellable-exit helper extension; never silently issue legacy irreversible numeric exit from the app. Add isolated model/flow checks and an opt-in scripted native AppKit harness.

## 0.3.49

- Persist unfinished ordinary Cancel Quit restoration before compensation. Retry it on startup with charge control disabled; require helper acknowledgement and saved completion before admitting new charge or LED control.
- Keep recovery obligations out of portable configuration backups and preserve them during read-only CLI inspection. Numeric firmware exit rollback remains separate, unfinished work.

## 0.3.48

- Restore ordinary charge state when exit is cancelled after retained inhibition or an ambiguous cleanup request. Keep failed cancellation recovery reachable and require it before re-enabling control. Numeric exit commit remains a separate unresolved lifecycle boundary.

- Skip global Shortcuts parameter registration for alternate-data-directory runs. Replace historical Shortcuts test counts in the compatibility card with current availability and permission requirements.

## 0.3.47

- Add optional Sparkle 2.9.6 integration with strict publisher-key, fixed-feed, version, channel and archive admission. Automatic checks and downloads remain opt-in; packages without a publisher key retain manual updates.
- Add authenticated local feed preparation, signed stable/preview history, exact package verification and disposable-app SDK installation tests.

- Target macOS 11 in development packages, including universal binaries and the Swift concurrency compatibility runtime. Preserve each release's verified minimum system version in signed update feeds; older-system runtime validation remains pending.

- Keep the prepared-install settings-reset barrier when service maintenance rejects a subsequent SDK check. Add real prepared-installer resume and maintenance-rejection/retry fixtures.

- Share the signed-update SDK lifecycle with isolated runtime fixtures, and synchronize SDK preferences and check state with the settings model. Clear stale errors when a new SDK-owned check begins while retaining errors within the current cycle and preserving prepared-install barriers.

## 0.3.46

- Stage and verify development helper updates before stopping the existing service. Installation now reuses the verified service-stop and recovery-record checks before replacing files.
- Reject unsafe installation paths, modified service configurations, and incomplete installations. Bootstrap or replacement failures attempt guarded rollback; unresolved recovery retains installed files and backups.
- Add isolated fresh-install, upgrade, staging, stop, bootstrap, rollback, and unsafe-path scenarios.

## 0.3.45

- Restrict the development helper uninstaller to the exact installer-generated launchd configuration before service actions; recheck it before requesting recovery restart.
- Report failed recovery restarts accurately, retaining helper files and recovery records.

## 0.3.44

- Verify the development helper job and processes have stopped before removing its files; retain files when state cannot be verified or recovery remains pending.
- Add isolated failure and recovery-path tests for the manual uninstall script.

## 0.3.43

- Add signed legacy helper file removal using a bounded administrator-authorization request and kernel audit-token client identity. Restore owned hardware state and require all recovery-record paths to be absent before deleting the two fixed installation files, then unregister the job. Retain partial progress for retry, refuse new hardware mutations while removal is pending, verify final file/job absence, and offer the modern registration route after successful legacy removal on macOS 13+. Actual signed administrator operation and old-system runtime remain unverified.

## 0.3.42

- Add a macOS 11/12 native helper registration backend using system administrator authorization and matching app/helper signing requirements. Run blocking authorization/removal off the main thread, release authorization on success and failure, and reject overlapping registration/removal. Refuse normal app termination during an in-flight service operation and prevent registration after quit preparation starts. Preserve ownership/conflict checks; legacy unregistration stops the job and retains installed files for explicit removal. The distributed app still requires macOS 13; actual legacy installation is unverified.

## 0.3.41

- Add a first-run/reopenable setup wizard with a preview before applying charge limits, ambient-temperature protection, sleep/discharge choices and optional calibration schedules. Preserve existing control permissions, named tasks and observation history; reject locked, interrupted-reset and active-calibration edits. Add task names to schedule editing and execution history. Accept the full 25–50°C threshold range generated by the 15–40°C ambient selector.

## 0.3.40

- Add confirmed restoration of default app settings, scheduled tasks and layouts. Disable actuation before owned-session cleanup, retain settings for retry after cleanup/storage failures, preserve observation history and managed/unknown preferences, refresh existing UI objects, and refuse reset while update work or an administrator lock is active.

## 0.3.39

- Add a separately selected BCLM-only numeric profile for 50 legacy Intel notebook identifiers. Preserve the 17 paired CH0B+BCLM profiles, never touch CH0B on the new path, separate recovery journal kinds and retain fixed capability/session/protection/exit checks. Physical model and OS behavior remain unverified.

## 0.3.38

- Reuse the final signed embedded helper for the standalone service copy, preserving the same code identity in native and universal downloads.

- Ship compiled downloads with matching helper scripts, CLI, bilingual usage instructions and setup/status guides in a consistent directory layout. Verify signatures, architectures, languages and embedded/standalone helper equality before archiving.

- Add read-only installed-service classification with bounded file, permission and signing checks. Block app registration/removal when root-installed files are incomplete, conflicting or have unverified ownership.
- Add version-gated presentation fallbacks, complete macOS 11-target source compilation, portable Swift runtime packaging and older-helper metadata. The supported app minimum remains macOS 13; pre-13 installation/removal and runtime acceptance remain incomplete.
- Add chronological native accessibility reading nodes and macOS 12 audio-chart descriptors for the fallback history graph. Direct fixtures and mounting pass; actual VoiceOver reachability, audio playback and older-system acceptance remain unverified.
- Package and verify exactly the English and Simplified Chinese resources, preserving all format arguments, shortcut tokens and encoded policy values.

- Limit interface resources to Simplified Chinese and English. Remove other translation tables and require both supported languages in native and universal packages.

- Add a version-gated login-startup controller: native registration on macOS 13+, owned one-shot user LaunchAgent fallback for earlier systems, explicit migration/readback and refusal of unsafe records. Add isolated dual-architecture tests; real login and older-system runtime remain unverified, and the app minimum stays macOS 13.

- Isolate hardware-service registration behind a macOS 13 backend while keeping status/preflight available without that API. Refuse unavailable removal before changing app control state, retain layout/signature/legacy checks, and add fake-backend tests for both architectures. Earlier native installation and login-startup compatibility remain pending; the app minimum stays macOS 13.

- Add macOS 11-compatible date display with preserved modern styles and localized calendar/time-zone fallback. Keep unavailable effective Low Power Mode state distinct from off, block unknown-state menu toggles, gate power notifications and add legacy symbol tinting with bitmap checks. Full older-system support remains incomplete; the packaged minimum stays macOS 13.

- Separate framework-independent automation providers from macOS 13 App Intents declarations. Guard shortcut setup, link App Intents weakly, preserve existing actions/parameters and validate native/universal metadata plus macOS 11-target provider binaries. Full older-system support and runtime indexing remain unverified; the packaged minimum stays macOS 13.

- Use macOS 11-available URLSession delegate streaming for bounded release downloads. Preserve anonymous requests, redirect restrictions, exclusive files and verification; terminate disallowed redirects promptly and propagate cancellation through transfer/hash cleanup. Add injected transport checks and dual-architecture availability compilation. The packaged app minimum remains macOS 13.

- Adapt all app localization lookup calls to macOS 11-available Foundation APIs while preserving the 524 existing translation keys, typed format arguments and plural rules. Add native language comparisons for all 34 formatted app keys and production minute formatting. App UI/automation/registration compatibility remains incomplete; the packaged minimum stays macOS 13.

- Remove macOS 12-only localization and default IOKit port references from shared policy/hardware paths. Preserve translation keys and HTTP formatting, and add dual-architecture macOS 11 availability compilation. The packaged app still requires macOS 13 pending UI, automation and registration compatibility work.

- Restrict direct CLI charge actions to the four public verbs. Reject internal lifecycle commands and ordinary direct control on selected numeric firmware models before helper IPC; preserve model-independent recovery and app-owned numeric policy control.

- Include MacBookPro13,1–13,3 and MacBookPro14,1–14,3 in numeric firmware protocol selection. Reuse the fixed transaction, inflow ownership and sleep/exit paths; retain byte-format, internal-battery and service compatibility checks. This does not extend the app deployment target to older macOS versions.

- Add platform-specific ordinary charge planning for known Apple silicon families. Select legacy CH0C by presence, distinguish pause/discharge/retained values, preserve allowance reset order, and recover owned CH0C=1 states. Keep generic Intel and modern fixed-key validation separate.

- Include MacBookPro15,1–15,4 and MacBookPro16,1–16,4 in fixed numeric firmware selection. Retain architecture, internal-battery, typed-key, service-protocol and recovery requirements; physical effects remain unverified.

- Add native English and Simplified Chinese app localization: 524 interface/status entries, five App Shortcut phrases, plural rules and system language fallback. Keep persisted enum values and control protocols unchanged. Validate compiler extraction and native bundle lookup during development checks.

- Honor the ordinary pause-on-sleep opt-in independently of the current charge action. With it off, release sleep protection without replacing charge state; with it on, attempt inhibition before releasing protection and recover failed root preparation. Keep numeric projection and the special multi-display path separate.

- Add a coordinated multi-display Discharging sleep-entry path for matching updated app/helper builds: carry bounded display/phase metadata with the accepted discharge action, request allowance and sleep protection independently, then declare local user activity. Preserve recovery and report failures separately. Physical behavior remains unverified.

- Establish a fresh ordinary charge session with inhibition before requesting required sleep protection, then enter the requested charge mode only after protection succeeds. Reuse healthy sessions without repeating bootstrap.

- Bind each updated app policy round to a helper-instance and sleep-event context. Reject stale charge/protection requests across sleep/wake, preserve opt-in and recovery responsibility for confirmed unexecuted requests, and reacquire protection on a fresh round.
- Disable the dedicated popover manual-discharge button while automatic discharge is enabled, including its Stop presentation. Check the current setting before accepting a captured click.

## 0.3.37

- Add experimental numeric firmware control for three selected Intel Air profiles, with typed capability checks and explicit refusal when the required helper protocol is unavailable.
- Integrate app policy, atomic action/sleep plans, session ownership, sleep/wake handoff and daily-limit exit handling. Refuse ambiguous or expired ownership until cleanup succeeds and control is explicitly enabled again.
- Add exclusive charge-backend recovery and owned process-local inflow assertions. Preserve pending recovery after ambiguous acknowledgements or failed cleanup; release owned assertions before changing backend or relinquishing control.
- Explain numeric firmware behavior in the charge-control page and disable ordinary sleep/quit switches that do not apply to that channel.
- Expand isolated policy, helper, journal, crash and application lifecycle coverage. No physical Intel charging, discharge or sleep effects are claimed; special multi-display behavior and broader hardware coverage remain unverified.

## 0.3.36

- Read the administrator settingsLock preference, off by default. Restrict interactive charge-policy editors, quick profiles, backup restore and the right-click charging toggle, with a visible lock notice.
- Re-check the current restriction before each protected edit, including bindings and input drafts created before locking. Observe preference changes and retain periodic refresh.
- Keep mode actions, Top Up, Low Power Mode, appearance, background tasks, automation and recovery on their existing paths. MagSafe controls remain separate.
- Add isolated binding, preference-observation and persistence regressions. The user confirmed default menu-bar right-click opening/closing on the current Mac.

## 0.3.35

- Route the charge-control mode picker through the shared explicit GUI mode request. Clear current-percentage Pause state, save accepted changes immediately, and enforce the existing connection and calibration guards.
- Apply accepted mode changes to the policy engine before reading telemetry, so cancellation cannot resume an old calibration stage after a temporary read failure.
- Let quick profiles cancel interrupted calibration through the same Automatic-mode request and clear stale checkpoints.
- Add production-binding regressions for the Pause round trip, unplugged requests, interrupted calibration, failed telemetry and profile cleanup.

## 0.3.34

- Configure menu-bar right-click to toggle the popover, open Settings, toggle charging, or toggle Low Power Mode. Left click and Command-3 always toggle the popover.
- Toggle charging between conditional current-percentage Pause and ordinary charging with a 100% daily target. Preserve selected telemetry and interrupted calibration, and clear runtime Sailing holds when starting full-target charging.
- Require the system-actions opt-in and available service support before the Low Power Mode shortcut; invert actual system activity instead of a saved preference.
- Add isolated routing, preference, policy and IPC checks. Global settings locking and physical hardware effects remain incomplete or unverified.

## 0.3.33

- Apply scheduled Pause at the current selected control percentage only in eligible policy phases. Retain the original policy when the phase or reading is unsuitable, and record the skip while consuming the scheduled occurrence.
- Project current and same-batch policy states on an engine copy; preserve an interrupted calibration until explicit continuation or cancellation.
- End an active calibration immediately when a scheduled Pause is accepted, including when a later task starts a new calibration in the same refresh. Keep Sailing history and record intermediate daily-limit changes.
- Distinguish accepted strategy updates from confirmed hardware effects in execution history; explicit schedule mode requests clear the current-limit Pause flag.

## 0.3.32

- Let the Top Up and Discharge buttons stop their active operation and enter persistent Pause without changing the daily charge limit. Show the corresponding Stop label while the operation is active.
- Use the current policy phase for this toggle, including automatic discharge; a thermal wait does not become a Stop selection solely because Top Up remains configured.
- Preserve explicit mode requests from CLI, URLs and Shortcuts. Add isolated production-model checks for repeated clicks, full charge, persistence, thermal state and unplugged Top Up.

## 0.3.31

- Stop compositor animation when the power-flow host shrinks to zero size, and restart correctly when usable geometry returns.
- Includes the power-flow performance optimization from the source-only 0.3.30 tag.

## 0.3.30

- Move power-flow arrows with system layer animation while keeping telemetry labels and power-width paths outside frame updates. Preserve the two-second cycle and charging/discharging directions in the dashboard and compact popover.
- Keep Reduce Motion, focus pause, hide/detach cleanup and resize behavior; live telemetry does not restart unchanged animation geometry.
- Add private layer lifecycle checks and native visible-animation performance validation.

## 0.3.29

- Persist the daily Sailing checkpoint and restore charging versus holding history across app restarts; preserve older configurations without the new field.
- Record whole-percentage restart boundaries separately from the fractional runtime Sailing boundary, with the Top Up exception and minimum-target ordering.
- Reset target history when the daily limit changes through the GUI, CLI or Shortcuts. Carry it through calibration reconstruction, and clear it on portable backup restore.
- Share production policy evaluation with isolated telemetry fixtures; stable samples and read-only CLI explanations do not rewrite settings.

## 0.3.28

- Separate Top Up from the ordinary charging temperature pause in fresh configurations; add an independent optional Top Up thermal guard. Older saved policies retain their previous temperature behavior until explicitly changed.
- Preserve thermal-exit Pause at full charge when protection is disabled, including subsequent updates and later recharge.
- Cover legacy/new preference round trips, backup restore, mode isolation and production protection ordering with injected actuators.

## 0.3.27

- Evaluate an established ordinary five-minute thermal wait before Sailing and integer target projection; compare its target at control precision.
- Preserve confirmed thermal state and selected protection when temperature is temporarily unavailable. Resume charging when the cooling window completes; renewed heat can start a fresh wait immediately.
- Move a completed thermal wait to target pause, including at 100%, and exit disabled thermal protection through a pause transition. Clear thermal state on explicit mode changes.

## 0.3.26

- Prevent a pause from degree hysteresis from being reused as an existing five-minute window when switching behavior at low charge.
- Includes the low-charge window correction from withdrawn development build 0.3.25.

## 0.3.25 (withdrawn)

- Preserve an existing five-minute thermal pause below its 20% entry threshold until the battery falls below 15% or the cooling window completes.
- Keep fresh low-charge readings, explicit mode changes, calibration and optional degree hysteresis independent of that continuation rule.

## 0.3.24

- Add a read-only live application-state action alongside the existing power-flow getter.
- Carry typed policy phases through ordinary charging, Sailing, pauses, thermal protection, Top Up and calibration. Preserve legacy decision decoding.
- Reject unavailable runtime state instead of guessing from configuration or presentation text.

## 0.3.23

- Correct fixed MagSafe green to ACLC 2 and use the native orange-blink pattern 6; retain legacy value 3 for readback and recovery.
- Expose orange blinking in settings and the LED shortcut. Require the exact native-encoding capability before green/blink setters, so older services receive only read-only inspection.
- Preserve captured-state recovery for native patterns and legacy journals; suppress native blink during sleep and restore the selected pattern on wake.
- Make the dedicated Pause Charging shortcut set the current selected control percentage as its limit, reject invalid/below-20% readings, cancel temporary targets, and resume ordinary policy after the percentage falls. Explicit manual pause remains indefinite.
- Add fixed-value, native-pattern, same-boot recovery, pause and injected service-compatibility checks.

## 0.3.22

- Keep ordinary 100% targets and Top Up available for system-managed top-off instead of forcing charge inhibition at full. Top Up remains active until unplugged or explicitly changed.
- Add a separate full-charge decision flag, a full/managed-top-off menu-bar state, and active-policy green MagSafe indication without changing observed telemetry.
- Release selected until-target sleep protection at full, including single-precision boundary values; preserve calibration requirements and existing temperature pauses.
- Refresh the menu-bar presentation when its decision or control configuration changes, retaining the render cache.
- Add policy, compatibility, indicator and injected production-model full-charge regressions.

## 0.3.21

- Compare ordinary daily charge/discharge targets in whole percentage bins using single-precision input values, including fractional hardware readings and fractional configured limits.
- Preserve fractional Sailing lower boundaries and the independent reserve/calibration behavior.
- Add boundary regressions and injected production-model completion checks that release selected sleep protection after stopping discharge at 80.6% for an 80% target.

## 0.3.20

- Resolve ordinary manual/automatic discharge and target completion before the charging-temperature gate, including unavailable temperature readings. Keep required lid protection and the optional calibration-temperature enhancement.
- End manual discharge on confirmed unplugging, while preserving an acknowledged input-cut fallback.
- Clear stale charging-temperature windows when entering discharge, and stop completed daily limits below 100% before classifying a thermal wait.
- When the discharge reserve is above a lower target, hold charging off instead of requesting charge pulses at the reserve; preserve manual completion even when temperature prevents recharge.
- Add policy and injected production-model regressions for temperature/discharge priority, reserve conflicts, completion and calibration isolation.

## 0.3.19

- Restore user-selected idle behavior during ordinary discharge: open-lid discharge no longer forces the idle assertion introduced in 0.3.18. Required closed-lid and calibration protection is retained.
- Keep selected until-target sleep protection during confirmed thermal waits, using a typed decision flag; release it for Sailing holds and manual pauses.
- Preserve Top Up and departure targets while temperature protection pauses charging. Apply the inclusive 20% heat-protection exemption and 20% Sailing floor.
- Add policy, legacy-decision and injected production-model regressions for thermal wait, cooling, target completion and optional idle behavior.

## 0.3.18

- Remove the separate clamshell-discharge gate. Manual and automatic discharge now select required protection from lid state while preserving the hardware-control opt-in.
- Require idle protection during active discharge, full protection with a closed or unreadable lid, and acknowledge required protection before power commands. Keep explicit unplugging authoritative over an owned input cut.
- Refresh enabled control immediately on lid edges and release full protection on reopening when the optional until-limit setting is off. Keep idle protection until discharge completes.
- Make the display-sleep preference available independently of the optional until-limit setting. Add legacy-configuration, policy-transition and injected production-model regressions. Physical lid/discharge behavior remains unverified.

## 0.3.17

- Require an acknowledged system/lid sleep override before sending charge or discharge commands for a protected session. Capability detection alone no longer permits the charge action.
- If protection fails, disable control and attempt restoration before any new charge action; preserve cleanup after a later charge-command failure.
- Add injected production-model regression coverage for both charge and discharge ordering. No physical power operation was performed.

## 0.3.16

- Reset the live calibration engine, displayed phase and interrupted flag when an external start request clears its checkpoint.
- Preserve interruption for ordinary checkpoint-bearing updates and keep the running hardware-control opt-in, including correcting a stale saved flag.
- Retain the last valid configuration on reload errors. Added actual-Intent/production-callback regression checks in an isolated configuration.

## 0.3.15

- Make calibration sleep protection independent of the optional until-limit setting and allow closed-lid calibration draining/returning.
- Preflight required sleep support and stop/restore on failed protection. Add default-off foreground lid-lock requests with one attempt per closure.
- Use schema-2 sleep journals and migrate legacy uncertain operations before compensation; older schema-1-only helpers refuse the new format.

## 0.3.14

- Journal setting, active and restoring phases so a failed persistent setter cannot clear recovery solely from cached false readback.
- Require exact sleep-interface and recovery-protocol capability fields. Added stale-cache, legacy-record and save-barrier fixtures.

## 0.3.13

- Added opt-in system/lid sleep control through fixed helper commands and dynamically resolved power-management interfaces; disabled by default.
- Added a separate persistent sleep-recovery record: global state is recovered across boots, while a prior boot’s lid flag is never replayed. Display assertions remain process-owned.
- Added helper heartbeat, console-user, sleep-entry and exit cleanup; preserve an already-disabled global sleep setting and report partial restoration failures.
- Use physical adapter presence during owned discharge, keep idle sleep inhibited during active calibration, and separate display-sleep preferences from system/lid control.
- Added fake/file recovery fixtures and abrupt subprocess boundaries. Physical lid/display/sleep behavior remains unverified; the installed helper was not updated.

## 0.3.12

- Added deferred native quit handling: finish session cleanup and, after owned active discharge, wait for stable OS power-source recovery before exiting.
- Suspend policy refreshes and new in-app hardware actions during quit preparation; preserve the selected restore / retain-charge-inhibition policy.
- Report cleanup errors and power-state timeouts with retry, cancel and explicit exit choices. Cancellation disables charge control and keeps the app open; interrupted calibration requires explicit continuation.
- Added pure exit-policy tests, injected production-model checks and a native fake-only AppKit termination harness. Real discharge exit, display transitions and logout remain unverified.

## 0.3.11

- Added an application-menu update window and settings card, manual checks and opt-in checks every 12 hours.
- Select the highest compatible published SemVer release, with optional development previews and architecture-specific packages.
- Download ZIPs only on request; enforce HTTPS host, size and pagination limits, verify published SHA-256 / available API digest, and preserve macOS quarantine metadata.
- Keep application and privileged-service replacement manual; automatic checking defaults off and sends no battery readings or device identifiers.
- Added deterministic release-selection and download-validation fixtures plus an optional anonymous public-network smoke test.

## 0.3.10

- Prevented status-item image reassignment when the observed label and semantic appearance are unchanged.
- Ignored appearance notifications whose old/new appearance names match; updated tooltips independently from icon rendering.
- Added a regression fixture for 1000 repeated callbacks while preserving updates for real appearance, display, telemetry and power-state changes.
- Supersedes the withdrawn 0.3.9 preview, whose native validation exposed sustained status-item redraws. Its release remains a draft.

## 0.3.9

- Added dynamic-status, monochrome battery, colored battery and OpenCharge menu-bar icon styles.
- Battery icons use a continuous fill from observed OS charge; charging, plugged discharge, connected idle and unknown data remain distinct.
- Added opt-in yellow icon tint for the system's actual Low Power Mode, updated through read-only power-state notifications.
- Icon-only display now hides text without changing the selected icon style. Numeric-only modes stay icon-free.
- Added production projection/rendering checks and light/dark contact-sheet verification; retained existing display/default preferences.

## 0.3.8

- Added a separate same-boot MagSafe recovery journal, sharing the helper's private directory and lifetime lock with charge recovery.
- Recover captured LED values before new LED actions; preserve external changes and keep failed restoration retryable.
- Reuse a durable record when it already covers both blink states, avoiding a disk sync on every blink.
- Added abrupt-subprocess LED recovery and shared-store isolation fixtures. Physical LED/crash recovery remains unverified; the installed helper is unchanged.

## 0.3.7

- Added a bounded, boot-scoped write-ahead journal for helper charge writes, with startup compare-and-restore before accepting new charge actions.
- Added private file ownership/permission checks, descriptor-relative operations, exclusive directory locking and synchronized atomic replacement.
- Added terminated-subprocess recovery fixtures using fake registers. The installed helper is unchanged; physical crash recovery remains unverified.

## 0.3.6

- Added a direct native popup editor entry in settings and Command-4.
- Kept editing sessions separate for preview and real popup, and reset them on close without resetting the saved layout.
- Added a persisted popup animation preference; system Reduce Motion always takes precedence.

## 0.3.5

- Added an explicitly owned native status item/popover and Command-3 to activate the real status button.
- Kept preview and status popover consumers independent, so closing one cannot disable another active consumer.
- Added a standard settings window, visible energy-read activity and shared appearance preferences.
- Preserved four menu display modes with deterministic label checks and kept the app running after its windows close.
- Verified real anchored popup open/toggle/Escape closure and energy pause; the user manually confirmed real-popup sorting on the current Mac.

## 0.3.4

- Fixed popup reordering with native drag handles and full-row destinations while preserving accessible arrow controls.
- Limited accepted drags to visible components in the same preferences instance; invalid drops leave order unchanged.
- Verified long press and bidirectional row drops in the popup preview; native status-item lifecycle remains separate.
- Renamed the edit footer to Done Editing to describe immediate persistence accurately.

## 0.3.3

- Unified read-only temperature selection across the app, CLI and native automation, with a fixed SMC battery sensor and identified registry fallback.
- Preserved alternate temperatures, separated raw/nominal capacity and macOS health/maintenance fields, and recorded source metadata in new history/CSV entries.
- Added twenty-six deterministic telemetry checks and legacy history compatibility checks; no physical hardware effects are claimed.

## 0.3.2

- Organized application lifecycle, model, navigation, shared components and individual views into separate files.
- Added English/Chinese entry documentation, architecture, usage/status guides, contribution/security policies and GitHub collaboration templates.
- Removed product-specific comparison material, local investigation notes and brand-specific detection/messages.
- Added a single deterministic verification entry point and preserved stable runtime behavior and third-party notices.
- Removed local source paths from packaged executable debug maps before signing.

## 0.3.1

- Added configurable popover components, inline editing, accessible reordering and preview.
- Coordinated energy queries across independent dashboard and popover consumers.

## 0.3.0

- Added dashboard layout/specification preferences and independent focus/background display snapshots.

## 0.2.x

- Added policies, recurring schedules, calibration checkpoints, configuration backup and diagnostics.
- Added fixed hardware plans, ownership/readback recovery, optional LED and power-mode control.
- Added App Intents, measured power flow, energy attribution and universal packaging.
