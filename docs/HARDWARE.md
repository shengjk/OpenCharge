# Hardware support and evidence — 0.2.5

## Protocol sources

- [beltex/SMCKit](https://github.com/beltex/SMCKit/blob/master/SMCKit/SMC.swift), MIT: 80-byte AppleSMC ABI, driver selector 2, commands 9/5/6, missing-key result 132. OpenCharge uses initialized byte buffers rather than Swift nested-struct layout.
- [actuallymentor/battery](https://github.com/actuallymentor/battery/blob/main/battery.sh), MIT: modern CHTE four-byte 01000000/00000000; legacy CH0B+CH0C one-byte 02/00; adapter inhibition CHIE 08/00, CH0J or CH0I 01/00. We independently implement these fixed operations, without its sudoers/updater policy.
- [zackelia/bclm](https://github.com/zackelia/bclm), MIT: BCLM/CHWA numeric firmware limits differ from active charge inhibition. Its current README reports macOS 15+ entitlement restrictions. The development source includes an explicitly selected BCLM-only Intel writer; physical effects remain unverified. No arbitrary fallback or security bypass is implemented.
- SDK IOPowerSources/IOKit headers: real battery and power-source telemetry. Temperature in the AppleSmartBattery IORegistry is centi-Celsius, as corroborated by [beltex/SystemKit](https://github.com/beltex/SystemKit) and [exelban/stats](https://github.com/exelban/stats); it is not raw Smart Battery tenths-Kelvin.

License notices remain in docs/licenses. Only application source and required notices belong in source distributions.

## Eligibility and protocol validation

The generic ordinary profile removed the original two-model allowlist in 0.2.5 and requires an internal battery and recognized SMC byte layout/state. Development source additionally selects platform-specific ordinary semantics for 29 known Apple silicon model identifiers; numeric Intel selection is separate. A model match never bypasses key-state validation or authorization. This is not a physically validated hardware matrix.

For the generic ordinary profile, CHTE takes precedence. If it exists with an unexpected format or read error, control fails without falling back to legacy writes. Without CHTE, BOTH CH0B and CH0C must be present and recognized. Force discharge separately requires a recognized adapter key, preferring CHIE, then CH0J, then CH0I. Missing adapter control does not prevent normal charging actions, but forced discharge is refused. Unknown adapter state refuses the profile.

The complete operation plan and its original-state snapshot are validated before any write. Root authorization remains required. Every mutation has readback. No caller can pass raw keys, arbitrary values, selectors or shell commands through the daemon IPC. The transport and fixed-key planner are separated so tests exercise the same planner used by production.

The charge journal tracks only values actually changed by this instance. A helper-provided file store persists the fixed charge entries before each hardware mutation; ordinary read-only clients have no store. Original values survive multiple requests. Restore is a no-op before a write and preserves externally changed current values. Failed rollback entries remain retryable. Firmware operations are not atomic; identical values cannot identify their writer, and compare-and-restore has a race window. Same-boot helper restart attempts compare-and-restore using its validated record before new charge commands. Real hardware crash recovery, reboot behavior and entitlement restrictions remain unverified.

MagSafe is independent of charge eligibility. ACLC byte format and captured-state restoration are documented in MAGSAFE.md. Detection of a key never proves a connected adapter or physical LED effect.

## Read-only host evidence

2026-10-16T01:35Z: MacBookPro17,1, macOS 26.3. Outside the execution sandbox, the non-root diagnostic reported internal battery present, CHTE charge control, CHIE forced discharge, recognized format, physical effects unverified, and writes requiring privileged helper. No ACLC capability was reported. Inside the sandbox, earlier IOServiceOpen returned -536870174.

At the same read-only snapshot: OS 80%, raw 76.72%, 30.63°C, 11971 mV, 0 mA, 130 cycles, full/design capacity 4432/5103 mAh (86.85% ratio), adapter negotiated 55 W, measured input/system load 24.062 W. These readings are transient telemetry, not a charge-cycle or battery health diagnosis. Serial identifiers are excluded.

## Verification and remaining scope

Scripts/test-smc.sh injects byte transport into the production planner. 24 scenarios cover modern/legacy charge profiles and all three adapter keys, priority, no-op ownership, malformed/missing data, no battery, denied authorization, read errors, complete-plan preflight, snapshot races, readback mismatch, partial failure/rollback, restoration retry and external interference. No fixture accesses AppleSMC. Read-only production probing still identifies this host's original CHTE/CHIE profile after refactoring.

Universal cross-compilation and runtime verification are recorded in TESTING.md. A successfully built Intel binary is not proof of Intel hardware behavior. Actual charge cutoff, adapter inhibition, root entitlement availability, sleep/quit recovery, firmware-only Intel limits, model matrix and multiuser tests remain required for hardware support validation. The user later installed the 0.2.6 privileged helper with explicit read-only scope; authenticated connection was verified. No SMC write was performed.

0.2.5 universal binaries contain both arm64/x86_64 and pass strict signatures. On the existing Rosetta runtime, x86_64 telemetry and SMC read-only probing succeeded and all 24 fake protocol scenarios passed. This is cross-architecture execution evidence on the same M1 hardware; Intel firmware remains unverified.

## Same-boot charge recovery — 0.3.7

The helper uses `/var/db/org.opencharge.charged/charge-recovery.json` in a root-owned 0700 directory, with a 0600 regular file and an exclusive directory lock. File operations are descriptor-relative, refuse symbolic/hard links or unexpected ownership/permissions, and bound input to 8192 bytes. Records permit only the six fixed charge/adapter keys and their recognized values; no IPC request can provide paths or recovery bytes. Write-ahead snapshots are fsynced before firmware writes; completed restore entries are removed through fsynced atomic replacement. A failed disk save prevents the next hardware write. Cleanup failures retain entries for retry.

The record includes the kernel boot-session UUID. Same-boot entries block new charge actions until restored; a different boot discards the record without writing hardware. Startup recovery releases even a previous retain-on-quit session: retain is not a promise to survive a helper crash. A malformed record blocks charge control and is preserved for diagnosis. External current values outside the owned expected/previous states are left unchanged. Atomic file replacement does not make firmware compare-and-restore atomic, identify identical external writes, or guarantee power-loss durability.

The production planner and file store are tested with disposable fake registers, including terminated subprocesses at write/restore boundaries. These tests never restart the production daemon, create its root recovery directory or perform physical SMC writes. Since 0.3.8, LED recovery uses a separate bounded record in the shared private directory; persistent macOS Low Power Mode settings are deliberately excluded.

Recovery-directory safety/locking or boot-identity failures refuse daemon startup before its socket is changed. The directory lock stays held for the entire daemon lifetime, including when SMC is unavailable but power-mode service remains available.


## Experimental numeric firmware backend — 0.3.37

An injected controller implements only the fixed CH0B/BCLM profile for a caller-established eligible host with an internal battery. It requires one-byte `ui8 ` metadata, accepts recognized current values, and exposes bounded limits from 20 through 100 plus a separate internal inhibit target of 15. Read-only status uses CH0B and BCLM, consulting BSIn bit 0 only when CH0B is zero and BCLM is 15; unavailable BSIn leaves that control state unknown. It does not substitute OS charging or measured power flow.

Transactions save owned original/expected/previous values before writes and validate readback and the final full profile. Crash recovery compares owned values before restoring originals. Orderly exit applies a separate explicit target and relinquishes ownership only after validation and successful journal removal; subsequent restore must preserve that target. Malformed recovery data and incomplete rollback block further mutation. The recovery schema is distinct from the ordinary charge journal and uses the fixed `firmware-recovery.json` view in the same locked root directory. Compare-and-restore remains subject to external-writer races and cannot identify an identical external value.

The 0.3.37 helper and app connect these mutations through fixed requests and exclusive backend ownership. Process-crash fixtures establish recovery behavior for injected registers and local file operations only; real sleep, shutdown, charging effects, reboot and power-loss behavior remain unverified.


The production SMC client shares metadata/payload decoding with raw 80-byte frame fixtures. Its paired-profile read-only numeric probe selects MacBookAir8,1, MacBookAir8,2, MacBookAir9,1, MacBookPro13,1–13,3, MacBookPro14,1–14,3, MacBookPro15,1–15,4 and MacBookPro16,1–16,4 in an x86_64 process with an internal battery, then validates CH0B/BCLM metadata and recognized values. These seventeen identifiers select the paired numeric protocol; the legacy profile is described below. Other model families are not inferred from a similar name or readable key. This is not a physically validated hardware matrix. Model identity alone does not establish physical effects. Rosetta on an Apple Silicon model does not select this profile. `chargectl diagnose-smc` reports numeric read availability, limit and firmware charging-control state separately from ordinary charge capabilities. Direct diagnostic clients have no firmware recovery store and cannot use numeric write methods.

The development app and helper share this model selection. These Intel models require the numeric service protocol; an older service that only advertises ordinary control is refused rather than silently using ordinary charge commands. Source-only updates do not replace an installed service or enable hardware control.

A fixed numeric byte-write primitive rechecks metadata immediately before command 6. The 0.3.37 helper advertises `firmwareProtocol:fixedV1`, `chargeRecovery:ready` or `pending`, and `firmwareWrite:fixedV1` only for a readable selected profile with a recovery store. On the current MacBookPro17,1, the new native read-only diagnostic preserves recognized CHTE/CHIE observation and reports numeric read/write unavailable. This is a refusal check on Apple Silicon, not an Intel firmware validation.


## Experimental helper ownership and fixed numeric protocol — 0.3.37

The fixed inflow extension is advertised separately as `firmwareDischarge:inflowV1` for a readable selected numeric profile with a recovery store. It requests journaled CH0B/BCLM inhibition before acquiring the process-local `DisableInflow` assertion. The assertion is released before limits, inhibition, orderly exit, restoration or an ordinary backend switch. Failed release preserves ownership and prevents subsequent writes; failed acquisition attempts restoration. No caller can supply an assertion type or identifier. The helper requires an existing numeric session and a system sleep observer before accepting discharge, and refuses removal of a registered sleep target during discharge. Pending recovery is retried at sleep entry; failed sleep policy application also attempts cleanup immediately. Lease, console and shutdown cleanup use the same owned backend. The advertisement describes the implemented request protocol, not observed power flow or physical support.

App control additionally requires `firmwarePlan:atomicSleepV1`. Each `firmwarePlan:allow|inhibit|discharge:<target>` request accepts only 15 or 20...100 and publishes the action and sleep target together on the root observer's serial queue. Initial protected actions first establish an inhibit/15 plan, then obtain the required sleep protection before starting charging or discharge. Healthy discharge heartbeats reuse the owned inflow assertion. The app separately reads root-owned session status before cached control transitions; matching register values cannot establish continued ownership, and a lost session stops control until cleanup and explicit re-enabling. Ordinary sleep/quit boolean settings do not override the numeric state projection; the UI marks them inapplicable for this channel. Quit uses the actual Exit phase and acknowledges its explicit target before relinquishing ownership. Ambiguous replies retain cleanup responsibility, and disable, cancelled exit, backup restoration and service removal share acknowledged restoration. Existing installed helpers without this extension are refused for the selected numeric models. Special multi-display sleep behavior and physical transitions still require validation.

The privileged factory requires a firmware recovery store. Ordinary and numeric charge sessions share a serialized coordinator because their fixed keys can overlap. Switching restores the old backend before acquiring new ownership. Startup restores the sole pending backend; if both charge journals exist, it preserves both and refuses automatic writes. Failed cleanup blocks new charge requests until explicit recovery succeeds. A rejected numeric profile preflight leaves a healthy ordinary session intact.

The finite helper commands accept only canonical decimal limits from 20 through 100, a separate inhibit operation, read-only status, bounded sleep targets (15 or 20 through 100), sleep-policy removal and an explicit orderly-exit target. The existing active-console peer checks, framing bounds and charge lease still apply. Status reads do not renew that lease. Numeric sleep uses its configured target without switching to the ordinary charge backend; wake renews the lease for the app to re-enter its policy. The current app sends the numeric sleep target with its atomic charge plan and stages the exit target through the prepared-exit protocol described in [Quit and discharge recovery](QUIT.md). Watchdog, console change and service shutdown restore owned originals; successful explicit exit commits its target and clears ownership, so later cleanup leaves that target alone.

Helper removal refuses to remove recovery service files while any ordinary charge, numeric firmware, LED or sleep record remains, including unexpected record paths. The new code was tested only with injected callbacks, fake registers and current-user files; no new helper was installed or restarted and no physical setter was invoked.


### Sleep-transition admission (development source)

A helper built from current development source rejects late charge-control and sleep-policy requests after its IOKit sleep callback begins. Queries, restore and explicit exit cleanup remain available. The updated client distinguishes the exact non-execution reply from an ambiguous transport failure, preserves existing ownership, and retries control after wake. This requires matching updated app/helper source; an older client may report the temporary rejection as a control failure. This admission paragraph describes source behavior; it is not physical sleep evidence. The later host tests below identify the reviewed helper and the separately authorized control scope. This admission guard does not establish the remaining multi-display sleep-entry behavior or physical effects.


Current development app/helper source negotiates `chargeTransition:epochV1`. The helper changes its context at sleep, wake, recovery and console-owner changes and gives each process instance a distinct identity. One app policy round reuses one context for the fixed charge/protection requests, so a completed sleep/wake between requests also rejects the stale round. The app leaves coordinated sleep preparation to this helper instead of sending an independent ordinary sleep action. Older helpers retain the legacy path, and older clients do not gain the per-round context protection. Explicit recovery and exit cleanup remain available across transitions.


### Development multi-display sleep entry

Matching development app/helper builds advertise `dischargeSleep:displaySnapshotV1` with the independent event-context protocol. The app samples `NSScreen.screens` on its main actor and attaches one of two finite system/display variants to an ordinary force action or an atomic numeric discharge plan, only in the Discharging policy phase. Calibration discharge is excluded. The helper records the metadata only after that action succeeds, without a separate ownership or lease request. Old helpers receive existing commands.

At system sleep entry the helper requires a current discharge session, a snapshot at most 45 seconds old, a known physical adapter and closed lid, and no pending recovery. It then bypasses the usual sleep target for that entry: allowance uses the current exclusive charge backend, system/lid protection uses the existing recovery journal with the selected display preference, and a fixed local-user activity request follows the protection attempt even if it failed. Each result is recorded separately; any failure attempts existing charge/sleep restoration and keeps failed cleanup pending. Normal sleep acknowledgement is retained. Wake, recovery and console handoff clear selection and release owned protection/activity.

The display value is a bounded snapshot, not an instantaneous root-side `NSScreen` observation. Screen-parameter notifications request a new app policy round; the next accepted action atomically replaces or revokes selection. This implementation serializes independent attempts and does not reproduce or claim the completion order of asynchronous requests. User activity concerns display wake/idle behavior and does not establish a system-sleep veto. Native/model/OS and physical multi-display behavior remain unverified; the reviewed 0.3.54 helper was later installed for bounded ordinary charging tests, without physical multi-display or sleep acceptance.

## Apple silicon ordinary profiles in development source

The app package's helper selects the known Apple silicon adapter families using the physical model identifier and a recognized process architecture, including Rosetta. The selected families cover 29 identifiers. Unknown families retain the generic profile; a real internal battery and recognized byte states remain required.

For this platform, an existing CH0C selects the legacy family even when CHTE also exists. An explicit missing CH0C selects CHTE; a read error or invalid CH0C value fails without fallback. Legacy input control uses CH0I and modern input control uses CHIE, without substituting another adapter key.

Legacy allowance resets a present, recognized CH0B to zero, restores CH0I to zero and allows CH0C at zero. Ordinary inhibition leaves CH0B alone and sets CH0C to 2 after restoring input. Discharge sets CH0C to 1 before setting CH0I to 1. The existing `retainChargeInhibit` request now uses CH0C at 1 with input restored, separately from live inhibition. Modern behavior retains CHTE's four-byte encoding and CHIE's fixed 0/8 values. Missing input control prevents discharge while leaving ordinary charging available.

All mutations use the existing owned write-ahead journal, complete-plan validation, readback and compare-and-restore. New legacy CH0C=1 records are accepted only by the selected platform. An older/generic helper can refuse such a recovery record; restore with the matching updated helper before downgrading. An interrupted generic CH0B/CH0C record can be restored by the updated platform controller. Source-only updates do not replace the installed helper. Software fixtures do not prove physical cutoff, discharge, quit persistence, sleep or boot behavior on these models.

## macOS charging features

Apple documents a separate system Charge Limit on Apple silicon with macOS Tahoe 26.4 or later. It offers limits from 80% to 100%, resumes after a drop of more than 5%, and can occasionally charge to 100% for battery-state estimation. These are system behaviors, not guarantees made by OpenCharge's policy engine. The app does not currently report the system's selected limit or override its calibration behavior. See [Apple's charging documentation](https://support.apple.com/en-us/102338).

Numeric protocol selection in development source includes the six MacBookPro13,1–13,3 and MacBookPro14,1–14,3 identifiers. They use the same fixed CH0B/BCLM, owned inflow, sleep-target and exit protocol; they must not silently fall back to ordinary Boolean control when a matching numeric service is unavailable. Current packages target macOS 11, with weak-link and bundled concurrency-runtime packaging checks. This model selection does not establish physical compatibility or actual runtime behavior on macOS 11/12.


## Legacy BCLM-only Intel profiles

The development source selects a separate limit-only profile for 50 exact Intel notebook identifiers: MacBook1,1–4,1, MacBook5,1–5,2, MacBook6,1–10,1; MacBookAir1,1–2,1 and MacBookAir3,1–7,2; MacBookPro1,1–2,2, MacBookPro3,1–4,1, MacBookPro5,1–5,5, MacBookPro6,1–6,2, MacBookPro7,1, MacBookPro8,1–8,3, MacBookPro9,1–9,2, MacBookPro10,1–10,2, MacBookPro11,1–11,5 and MacBookPro12,1. These ranges describe the explicitly listed existing identifiers, not every possible number between the endpoints. An x86_64 process, an internal battery and recognized one-byte `ui8 ` BCLM data are still required. Rosetta on Apple silicon and neighboring identifiers do not qualify. The 17 existing CH0B+BCLM models retain their paired profile.

The legacy transaction reads and writes only BCLM: 100 permits charging, 15 inhibits it, and a public numeric target must be 20–100. It never resets or writes CH0B. Control-state observation is `(BCLM > 15) || ((BSIn & 1) != 0)`; a missing BSIn reading when it is needed remains unknown. This is a firmware control indication, not an observation of charging current.

A separate `bclmOnlyFirmwareV1` journal kind prevents either profile from replaying the other profile’s entries. Both use the existing bounded firmware recovery filename, same-boot ownership, pre-write journaling, readback and external-change preservation. The app accepts the explicit `firmwareRead:BCLM` advertisement only with the existing independently required recovery, writer, atomic-plan and discharge capabilities. The fixed session, protection, inflow ownership, sleep and exit paths are shared. Direct ordinary CLI charge actions are refused for these selected numeric models; recovery remains available. An older helper cannot silently substitute ordinary control.

Model selection and injected fixtures do not prove that the OS permits writes or that any of these notebooks charge, discharge, sleep or recover as intended. Some selected models cannot run the declared macOS 11 minimum natively. Actual older-OS and powered-off behavior remain unverified. Do not remove or downgrade a helper while its firmware recovery record remains pending.


## Bounded physical observation on one M1 model

A reviewed 0.3.54 development helper was installed on MacBookPro17,1 for an explicitly authorized test with the other charge controller temporarily exited. The fixed sequence was inhibit for 20 seconds, allow for 24 seconds, then restore and observe for 8 seconds. The service acknowledged all three commands. Charging stopped and reported current reached zero during the inhibit window. No positive charging current was observed during the allowance or final observation windows. Charging was observed later after the other controller was reopened; that later state cannot establish which earlier action caused resumption.

This is partial physical evidence for ordinary CHTE gating on one host. It does not validate successful standalone allowance, policy-limit cutoff, forced discharge, a full calibration, recovery after a crash/reboot, sleep behavior or other hardware models. OS-reported battery data may lag a control request; request acknowledgement and physical observations must be reported separately. No discharge, calibration, sleep, LED or Low Power Mode mutation was performed in this test.


A separate read-only 75-second observation after the test found two successive battery-driver `UpdateTime` values 60 seconds apart. This is one observed interval on one host, not a guaranteed refresh rate and not proof that data latency caused the earlier missing resumption. Future physical verification needs to account for reporting cadence and the helper's 45-awake-second control lease; simply extending a one-shot request's observation window past its lease would not validate sustained control.


## Fresh-driver physical follow-up

A second explicitly authorized test on the same MacBookPro17,1 used the already installed reviewed 0.3.54 helper, with the other controller temporarily exited. It allowed, inhibited and allowed again, renewing the same action about every 15 seconds. Each stage required a battery-driver timestamp strictly newer than its first acknowledgement. The three fresh observations reported charging at 1512 mA, not charging at 0 mA, then charging at 1553 mA. The complete test took about 135 seconds; the largest acknowledgement gap was under 17 seconds, within the 45-awake-second lease. Restore was acknowledged and the previous controller was reopened with its saved settings.

This follow-up establishes basic ordinary gating and independent resumption on that one host with that helper. It supersedes the initial missing-resumption observation above, without proving app-level policy cutoff, forced discharge, a complete calibration, sleep/boot or crash recovery, other binaries, OS versions or models. No service update, discharge, calibration, sleep, LED, Low Power Mode or system charging preference change was performed in this follow-up.


## Actual application above-target inhibition — 0.3.57

On the same MacBookPro17,1 with the reviewed 0.3.54 helper, the published 0.3.57 arm64 GUI enabled real hardware control while the other controller was exited. The temporary test policy used automatic mode, an 85% limit, Sailing off, automatic discharge off and enabled temperature protection at 40°C. The battery had reached 89% during preparation. A positive-current baseline reported charging at 1364 mA; the GUI then reported the service-confirmed Pause Charging action. A battery-driver snapshot about 67 seconds after observed activation reported not charging and 0 mA. Its driver timestamp was newer than activation plus fifteen seconds.

This establishes observed above-target inhibition through the actual GUI/model/service path on one host. Preparation exceeded the original start-percentage window, so the accepted result is the cutoff subset only. The intended three-stage application charging/stop/resume cycle and natural crossing of a fixed target remain unverified. Temperature protection was temporarily 40°C with explicit authorization; this was not a test of thermal cutoff at the normal 35°C setting.

The independent recovery guard stopped the identified test application, received a restore acknowledgement, and restored the original configuration byte-for-byte. Arming, GUI waiting, observation and recovery took about 164 seconds. The original 80% limit, 35°C temperature protection and disabled hardware opt-in were restored, both applications were reopened, and read-only checks found the service recovery-ready and Low Power Mode unchanged. This test did not update the helper or exercise discharge, calibration, sleep, LED or power-mode actions. Persistent daily takeover requires a separate user choice.


## Separately authorized basic daily pilot

Following the bounded test, the user explicitly selected persistent ordinary-control trial use. The app saved hardware opt-in with the original 80% daily limit, 5% Sailing width and enabled 35°C heat protection. Automatic discharge, calibration schedules, extra sleep/lock control, LED control and scheduled system power-mode changes stayed off. The competing controller exited.

Five read-only observations over about 122 seconds found the opt-in enabled, only one app instance, the service recovery-ready and charging current at zero. The identical published 0.3.57 app bundle was then copied to `~/Applications/OpenCharge.app`, with exact file/link manifests and strict signatures checked. Normal quit and reopening from that path retained hardware opt-in and policy, and the installed app again received Pause Charging confirmation. A later read-only check found the service ready, the other controller absent and current at zero. No helper update or login-startup change was made.

This was a basic daily pilot on one host. The observed battery was already above the daily target. Natural target crossing, application charging resumption, calibration, sleep/boot recovery and other model/OS behavior remain unverified. The app stops charging above the limit; this pilot does not actively discharge the battery to the target.


## Ordinary confirmed-exit recovery — 0.3.58

The ordinary prepared-exit extension preserves the fixed-key recovery journal across an explicitly confirmed graceful service exit. Preparation retains the normal watchdog, final confirmation selects retention, and pending recovery overrides retention. The next same-boot helper startup still restores captured original values; it does not treat the retained target as a new unrestricted default. Existing compare-and-restore protection against external changes is unchanged. See [Quit and discharge recovery](QUIT.md) for request, cancellation, compatibility and evidence limits. The matching 0.3.99 helper was later installed and exercised for application exit; see the observations below. The graceful helper shutdown path remains unverified on hardware.

A read-only observation on 2026-11-04 found OpenCharge not running and another controller active. The saved OpenCharge hardware opt-in remained enabled, but that does not show ongoing takeover. The pilot observations above are historical; no controller was switched by publishing the later releases.


## Bounded target-discharge attempt — 0.3.60

On 2026-11-04, an explicitly authorized one-host test used the published 0.3.60/build72 app, the same reviewed 0.3.54 helper and a 79% target from an 80% OS reading. The competing controller was normally exited and a single-display/open-lid preflight passed. A separate process guard was armed before activation, with a 360-second maximum and a 40°C monitoring stop threshold; the app retained 35°C charging protection.

About five seconds after activation, a sampled raw external-connected flag was false while the cable remained attached. The saved mode had returned to Automatic by the next sample. A transient -975 mA reading used a driver timestamp about five seconds after activation, below the test's stricter freshness threshold of activation plus fifteen seconds. Later snapshots showed 0 mA and 80%; the 79% target sequence was not achieved. This is a failed target-discharge acceptance, not proof of a completed discharge cycle.

The attempt ended early after approximately 223.5 seconds. The guard terminated only the bound app process, received a restore acknowledgement and restored the original configuration byte-for-byte. The competing controller was reopened; read-only checks found the helper recovery-ready, the app absent and the installed helper digest unchanged. No helper update, calibration or sleep test occurred.

Version 0.3.62 changes the corresponding decision: an acknowledged own input cut takes precedence over the ambiguous raw negative flag. Policy, sleep and LED connection projection agree. Unowned absence still restores control. The raw flag alone cannot confirm physical unplugging during an owned cut; broader unplug/replug and successful target completion with this fix require separate real-device validation.


## Sustained GUI discharge and target timeout — 0.3.62

A separately approved retry on 2026-11-04 launched the unchanged published 0.3.62/build74 app with hardware control off. After the independent guard was armed, the real Settings checkbox enabled the existing reviewed 0.3.54 service, and the Charge Control button started discharge to 79% from an 80% system reading. No external configuration write enabled the live model.

The guard window was at most 360 seconds including UI preparation. About 119 seconds elapsed before GUI discharge activation, leaving roughly four minutes of requested discharge. The mode stayed Discharge while the raw external-connected flag was false. New driver snapshots, timestamped more than fifteen seconds after GUI activation, showed negative current between -811 and -758 mA. The interface also showed Service confirmed: Active discharge and approximately -9.5 W. This confirms sustained discharge on this host through the ambiguous raw flag; the earlier premature return to Automatic did not recur.

The system reading remained 80%, so the 79% target-stop criterion was not reached in this run. A near-end independent read showed hardware percentage about 77.03%; it was not substituted for the selected system reference. At about 358.2 seconds the guard completed termination and acknowledged restore; the original configuration was restored byte-for-byte. The previous controller was reopened, and read-only checks found the service recovery-ready, the test app absent and the helper digest unchanged. No additional load, helper update, calibration or sleep test was introduced.

## Automatic stop at target — 0.3.99

On 2026-12-05, an authorized bounded test ran the published v0.3.99 ARM64 app on MacBookPro17,1 (macOS 26.3) with the matching helper. The app started with an isolated configuration, manual discharge to 90%, a 91% system battery baseline, and one online display with the lid open. The other controller was temporarily quit. The cable stayed attached, and the guard allowed the display to turn off while checking lid, topology, temperature and deadline.

At 231 seconds the battery still reported 91%, the app was in Discharge, and the input-inhibit register read `CHIE=8`. At 242 seconds the system battery reached 90%, the app had persisted Automatic, and the input register read `CHIE=0` while `CHTE` still inhibited charging. Those observations preceded cleanup. Cleanup received a restore acknowledgement, read both registers back at their pretest values and reopened the previous controller. This establishes target-stop behavior for the tested Apple silicon model and setup. Physical unplug/replug, sleep, calibration, and other Mac models remain outside this observation.

## Automatic limit transitions with scheduled changes — 0.3.99

On 2026-12-05, the published ARM64 app and matching helper ran with an isolated Automatic policy on MacBookPro17,1 (macOS 26.3). The system battery stayed at 90%. The initial 93% limit allowed charging at the control register. A scheduled change to 89% inhibited charging at 27 seconds. A scheduled return to 93% released inhibition at 50 seconds. The input-inhibit register stayed clear, and the battery reported no charging throughout this observation. The test establishes policy-to-register transitions and scheduled execution on this host. It does not establish a naturally crossing battery level or physical charging resumption. The guard acknowledged restore, verified the original register values, and reopened the previous controller.

## Ordinary app quit with charging paused — 0.3.99

On 2026-12-05, the published ARM64 app and matching helper ran on MacBookPro17,1 (macOS 26.3) with an isolated Automatic policy, a charge limit below the current 89% system reading, and the stop-on-quit option enabled. The original registers permitted charging. The app then inhibited charging without cutting input and exited successfully after a normal macOS application termination request targeted to its process and bundle.

For 52 seconds after the app exited, the helper remained running and readback retained `CHTE=1` with `CHIE=0`, beyond the ordinary 45-awake-second lease. Explicit restore succeeded afterward, returned both registers to baseline, and the previous controller was reopened. This establishes retention after ordinary app quit on this setup. Helper shutdown, sleep, reboot and power-off were outside the test.

## Recovery after abrupt app termination — 0.3.99

On 2026-12-06, the published ARM64 app and matching helper ran on MacBookPro17,1 (macOS 26.3). With the system battery at 89%, an isolated Automatic policy with an 88% limit and stop-on-quit enabled changed the registers from `CHTE=0, CHIE=0` to `CHTE=1, CHIE=0`. After the isolated app process was terminated with SIGKILL, the same helper process returned both registers to baseline. The first restored readback was 46.3 seconds after termination, with no explicit restore request. The previous controller was then reopened.

This exercised the ordinary awake lease after app loss before exit preparation. The readback establishes control-register recovery on this setup. Physical charging resumption and recovery across helper shutdown, sleep, reboot or power-off remain unverified by this run.

## Quit during active discharge — 0.3.100

On MacBookPro17,1 running macOS 26.3, two normal termination requests during input inhibition on 0.3.99 ended in SIGTRAP. Crash reports showed an AppKit constraint update exception involving the hosting view in the deferred termination loop. The isolated guard verified restoration and reopened the previous controller.

The 0.3.100 ARM64 build used the existing 0.3.99 helper with a temporary 79% target at 80% battery, an attached cable, one display and the lid open. Three consecutive observations showed battery power, both connection indicators false and `CHIE=8` with `CHTE=1`. At 2.22 seconds after the normal quit request, the app was still running, macOS reported AC power, both connection indicators were true and the original `CHIE=0, CHTE=1` state had returned. At 3.20 seconds the process had exited with code zero. The helper reported recovery ready, both registers matched baseline before cleanup and the prior controller was reopened.

This run verified the exit sequence and power-source transition. The current sample during input inhibition was 0 mA. Charging current, sustained discharge rate and a target percentage change require separate measurements.

### Read-only power telemetry

The shared app/CLI telemetry reader uses one serialized SMC connection for TB0T, PSTR, VD0R, ID0R and BRSC. PSTR is system-total watts (Float or sp78 metadata); measured DC input is Float VD0R volts × Float ID0R amps. Unsupported types, malformed sizes, unavailable keys and nonfinite/out-of-range readings fail independently. No charge-control keys, capability probes or helper writes are involved.

Each selected power metric carries its own source. IORegistry `PowerTelemetryData.SystemLoad` and `SystemPowerIn` are converted from mW and retained as alternate values; they are used when SMC acquisition fails. Missing data stays unavailable, while a valid measured zero stays zero. Input is only selected when the OS reports connected, which may be false during an owned input cutoff. This flag is not independent cable-presence evidence. Adapter ratings and signed battery current/voltage are separate and unchanged. Old JSON/history does not receive fabricated source labels.

Sensor labels/units are corroborated by the independent [Stats sensor list](https://github.com/exelban/stats/blob/master/Modules/Sensors/values.swift). Availability, refresh timing and numerical equivalence across all models are not yet physically verified. The power path does not decode B0AC/B0AV until their model-specific layouts are established.

### Hardware percentage source

The shared reader prefers the fixed read-only BRSC key. It accepts exact `ui8 ` (one byte) and `ui16` (two bytes) layouts. The latter follows the observed integer-reader conversion: big-endian input through 100 is used directly, otherwise the high byte is used. This normalization adapts a generic integer reader; it is not a declaration that BRSC has a fixed-point format. Unknown types, malformed sizes and results outside 0–100 remain unavailable.

The OS percentage, selected hardware percentage and raw current/full capacity ratio are separate fields. New telemetry and recent history identify the selected hardware source. If BRSC cannot be read, the validated raw-capacity ratio remains the identified fallback. Older records do not receive inferred source labels. Enabling hardware percentage makes the selected value the reference for policy decisions and automation; default OS-percentage operation is unchanged. BRSC and the ratio can differ by more than rounding at a particular instant.
