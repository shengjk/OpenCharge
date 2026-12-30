import Foundation
import AppKit
import SwiftUI
import ChargeCore
import ChargeHardware

@MainActor func targetDischargeChecks() throws {
 precondition(ProcessInfo.processInfo.environment["OPENCHARGE_DATA_DIR"] != nil)
 let draft = DischargeTargetDraft(text: "79")
 precondition(draft.target == 79 && draft.minimum(reserve: 30.1) == 31)
 precondition(draft.minimum(reserve: 15) == 20)
 for invalid in ["", "19", "101", "80.5", "1e2", "-70", "nan", "80%", "32 1", "00079"] {
  precondition(DischargeTargetDraft(text: invalid).target == nil)
 }
 precondition(DischargeTargetDraft(text: " 20 ").target == 20)
 precondition(DischargeTargetDraft(text: "100").target == 100)
 precondition(draft.remaining(system: 80.8, hardware: 75, useHardware: false) == 1)
 precondition(draft.remaining(system: 80.8, hardware: 75, useHardware: true) == 0)
 precondition(draft.remaining(system: 80.8, hardware: nil, useHardware: true) == nil)
 precondition(draft.remaining(system: .nan, hardware: 88, useHardware: false) == nil)
 precondition(draft.remaining(system: 79.999999, hardware: nil, useHardware: false) == 1)
 let original = try Configuration.load(), provider = PolicyStateRuntime.provider
 let suite = "org.opencharge.target-discharge."+UUID().uuidString
 let defaults = UserDefaults(suiteName:suite)!
 defer { try? original.save(); PolicyStateRuntime.provider = provider; defaults.removePersistentDomain(forName:suite) }
 var base = Configuration(); base.historyEnabled = false; base.notifications = false; base.systemActionsEnabled = false; try base.save()
 var sample = BatteryReading(percent:80,connected:true,charging:false,physicalAdapterConnected:true)
 var telemetryFails = false, refreshes = 0
 let model = ChargeModel(automaticRead: nil, dashboardDefaults:defaults,observeLid:false,screenLockRequest:{preconditionFailure("no locks")},readBattery:{if telemetryFails {throw HelperError.unavailable};return sample})
 func bytes() throws -> Data { try JSONSerialization.data(withJSONObject:JSONSerialization.jsonObject(with:JSONEncoder().encode(model.config)),options:.sortedKeys) }
 func reject(_ target: Double = 40) throws {
  let before = try bytes(), disk = try Data(contentsOf:Configuration.url)
  precondition(!model.startTargetDischargeFromGUI(target,persist:{_ in preconditionFailure("rejected request saved")},refresh:{preconditionFailure("rejected request refreshed")}))
  let after = try bytes();precondition(before == after)
  let diskAfter = try Data(contentsOf:Configuration.url); precondition(disk == diskAfter)
 }
 try reject() // The action cannot silently enable hardware control.
 model.config.hardwareEnabled = true
 for target in [Double.nan,.infinity,19,101,40.5,80,100] { try reject(target) }
 defaults.set(true,forKey:"settingsLock");try reject();defaults.removeObject(forKey:"settingsLock")
 model.config.policy.mode = .calibration;try reject();model.config.policy.mode = .automatic
 model.config.policy.automaticDischarge = true;try reject();model.config.policy.automaticDischarge = false
 model.config.policy.reserve = 40;try reject(30);model.config.policy.reserve = 15
 sample.physicalAdapterConnected = false;try reject();sample.physicalAdapterConnected = true
 telemetryFails = true;try reject();telemetryFails = false
 for invalid in [Double.nan,-1,101] { sample.percent = invalid; try reject() };sample.percent = 80
 model.config.policy.useHardwarePercent = true;try reject()
 sample.hardwarePercent = 39;try reject()
 sample.hardwarePercent = 70
 model.config.policy.pauseAtCurrent = true;model.config.calibrationCheckpoint = CalibrationCheckpoint(stage:.draining)
 model.config.policy.departure = Date().addingTimeInterval(100)
 let beforeSaveFailure = try bytes()
 precondition(!model.startTargetDischargeFromGUI(40,persist:{_ in throw HelperError.unavailable},refresh:{preconditionFailure("failed save refreshed")}))
 let afterSaveFailure = try bytes();precondition(beforeSaveFailure == afterSaveFailure)
 precondition(model.startTargetDischargeFromGUI(40,refresh:{refreshes += 1}))
 let saved = try Configuration.load()
 precondition(saved.hardwareEnabled && saved.policy.limit == 40 && saved.policy.mode == .discharge && saved.policy.pauseAtCurrent == nil && saved.calibrationCheckpoint == nil && saved.policy.departure == nil && !saved.policy.automaticDischarge && refreshes == 1)
 model.evaluatePolicy(ChargeSample(percent:70,temperature:30,connected:true));precondition(model.decision.action == .forceDischarge && model.decision.effectiveLimit == 40)
 model.evaluatePolicy(ChargeSample(percent:70,temperature:30,connected:false,physicalAdapterConnected:false,ownAdapterInhibited:true))
 precondition(model.decision.action == .forceDischarge && model.config.policy.mode == .discharge,"acknowledged own input cutoff must not invent unplug completion")
 model.config.policy.departure = Date().addingTimeInterval(60)
 model.config.policy.departureTarget = 20
 model.evaluatePolicy(ChargeSample(percent:40,temperature:30,connected:false,physicalAdapterConnected:false,ownAdapterInhibited:true))
 precondition(model.decision.action == .inhibitCharge && model.decision.effectiveLimit == 40 && model.config.policy.mode == .automatic)
 let completion = try Configuration.load()
 precondition(completion.policy.mode == .automatic && completion.policy.departure == model.config.policy.departure)
 model.config.policy.departure = nil
 // Completion returns to ordinary Sailing: hold within the band, resume only
 // at its lower boundary, then inhibit at the shared upper target again.
 for percent in [39.5,35.1] {
  model.evaluatePolicy(ChargeSample(percent:percent,temperature:30,connected:true))
  precondition(model.decision.action == .inhibitCharge && model.decision.phase == .sailing && model.config.policy.mode == .automatic)
 }
 model.evaluatePolicy(ChargeSample(percent:35,temperature:30,connected:true));precondition(model.decision.action == .allowCharge && model.config.policy.mode == .automatic)
 model.evaluatePolicy(ChargeSample(percent:40,temperature:30,connected:true));precondition(model.decision.action == .inhibitCharge)
 let held = try Configuration.load();precondition(held.sailingCheckpoint == true)
 var monitorOnly = held;monitorOnly.hardwareEnabled = false;try monitorOnly.save()
 let restarted = ChargeModel(automaticRead: nil, dashboardDefaults:defaults,observeLid:false,screenLockRequest:{preconditionFailure("no locks")},readBattery:{sample})
 restarted.evaluatePolicy(ChargeSample(percent:39.5,temperature:30,connected:true))
 precondition(restarted.decision.action == .inhibitCharge && restarted.decision.phase == .sailing && !restarted.config.hardwareEnabled,"restart after completion must preserve the hold without starting a new discharge")
 model.config.policy.useHardwarePercent = false
 precondition(model.startTargetDischargeFromGUI(35,refresh:{refreshes += 1}))
 let beforeStopFailure = try bytes()
 precondition(!model.stopTargetDischargeFromGUI(persist:{_ in throw HelperError.unavailable},refresh:{preconditionFailure("failed stop save refreshed")}))
 let afterStopFailure = try bytes();precondition(beforeStopFailure == afterStopFailure)
 model.config.policy.automaticDischarge = true
 precondition(model.showsManualDischargeControls, "a running manual session always needs its stop control")
 precondition(model.stopTargetDischargeFromGUI(refresh:{refreshes += 1}))
 precondition(!model.showsManualDischargeControls)
 model.config.policy.automaticDischarge = false
 precondition(model.config.policy.mode == .paused && model.config.policy.limit == 35 && refreshes == 3)
 model.evaluatePolicy(ChargeSample(percent:70,temperature:30,connected:true));precondition(model.decision.action == .inhibitCharge)
 // Mounting the card only stages its draft and must leave disk and policy unchanged.
 let disk = try Data(contentsOf:Configuration.url)
 let host = NSHostingView(rootView:TargetDischargeCard(model:model));host.frame = NSRect(x:0,y:0,width:680,height:480);host.layoutSubtreeIfNeeded()
 let afterMount = try Data(contentsOf:Configuration.url);precondition(disk == afterMount && host.fittingSize.height.isFinite)
 if let folder = ProcessInfo.processInfo.environment["OPENCHARGE_DISCHARGE_PREVIEW_DIR"], folder.hasPrefix("/"),let bitmap = host.bitmapImageRepForCachingDisplay(in:host.bounds) {
  host.cacheDisplay(in:host.bounds,to:bitmap)
  let url=URL(fileURLWithPath:folder,isDirectory:true);try FileManager.default.createDirectory(at:url,withIntermediateDirectories:true)
  if let data=bitmap.representation(using:.png,properties:[:]) { try data.write(to:url.appendingPathComponent("target-discharge.png")) }
 }
 model.config.hardwareEnabled = false
 print("PASS target discharge card: fresh adapter/percentage, range/reserve/lock/calibration/automatic mode guards, save failure, shared target, stale-state cleanup, target completion, Sailing hold/recharge/restart, stop-to-pause and nonmutating mount; isolated configuration and injected refresh, no real helper actions")
}

// Drive the ordinary app command boundary without opening a helper connection.
@MainActor func targetDischargeCommandChecks() throws {
 let original = try Configuration.load()
 let suite = "org.opencharge.target.commands." + UUID().uuidString
 let defaults = UserDefaults(suiteName: suite)!
 defer { try? original.save(); defaults.removePersistentDomain(forName: suite) }

 for rejectHold in [false, true] {
  var fixture = Configuration()
  fixture.hardwareEnabled = false
  fixture.systemActionsEnabled = false
  fixture.policy.stopInSleep = false
  fixture.policy.automaticDischarge = false
  fixture.historyEnabled = false
  fixture.notifications = false
  try fixture.save()
  let model = ChargeModel(automaticRead: nil, dashboardDefaults: defaults, observeLid: false,
   readBattery: { BatteryReading(percent: 80, connected: true, charging: false, physicalAdapterConnected: true) })
  model.config.hardwareEnabled = true
  precondition(model.startTargetDischargeFromGUI(79, refresh: {}))
  var commands: [String] = []
  var idle: [Bool] = []
  func drive(_ percent: Double, cutoff: Bool) {
   model.evaluatePolicy(ChargeSample(percent: percent, temperature: 29, connected: !cutoff,
    physicalAdapterConnected: !cutoff, ownAdapterInhibited: cutoff))
   let plan = SleepProtectionPlan.evaluate(controlEnabled: true, connected: !cutoff,
    physicalAdapterConnected: !cutoff, action: model.decision.action, percent: percent,
    target: model.decision.effectiveLimit, calibrating: false, idleUntilTarget: true,
    systemUntilTarget: false, allowDisplaySleep: true, lidClosed: false, ownAdapterInhibited: cutoff)
   model.applyHardwareDecision(plan, request: { command in
    commands.append(command)
    if rejectHold && command == "inhibitCharge" { throw HelperError.unavailable }
    return "fixture"
   }, setIdleSleep: { idle.append($0) })
  }
  drive(80, cutoff: false)
  drive(80, cutoff: true)
  precondition(model.config.policy.mode == .discharge && model.needsDischargeExitWait)
  drive(79, cutoff: true)
  let saved = try Configuration.load()
  precondition(saved.policy.mode == .automatic && saved.policy.limit == 79)
  precondition(saved.hardwareEnabled == !rejectHold && model.config.hardwareEnabled == !rejectHold)
  let expected = ["sleepPolicyOff", "forceDischarge", "sleepPolicyOff", "forceDischarge",
                  "sleepPolicyOff", "inhibitCharge"]
  precondition(commands == expected + (rejectHold ? ["restore"] : []), "Unexpected helper sequence: \(commands)")
  precondition(idle.last == false)
  if rejectHold {
   drive(80, cutoff: false)
   precondition(commands.last == "restore" && commands.count == expected.count + 1)
  } else {
   drive(79, cutoff: false)
   precondition(Array(commands.suffix(2)) == ["sleepPolicyOff", "inhibitCharge"])
  }
  model.config.hardwareEnabled = false
 }
 print("PASS GUI 80 -> 79 target: input cutoff, target hold, AC return, rejected hold restoration and persisted monitor mode; injected transport only")
}
