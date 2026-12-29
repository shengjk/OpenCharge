import Foundation

public enum ChargeMode: String, Codable, CaseIterable, Sendable { case automatic, paused, discharge, topUp, calibration }
public enum ChargeAction: String, Codable, Sendable { case allowCharge, inhibitCharge, forceDischarge, restore }
public enum CalibrationStage: String, Codable, Sendable { case idle, filling, holding, draining, refilling, returning, complete }
public enum ThermalBehavior: String, Codable, CaseIterable, Sendable { case fiveMinuteWindows, degreeHysteresis }
public struct ChargePolicy: Codable, Equatable, Sendable {
 public var limit = 80.0
 public var sailing = true
 public var sailingWidth = 5.0
 public var automaticDischarge = false
 public var heatProtection = true
 public var maxTemperature = 35.0
 public var thermalBehavior: ThermalBehavior? = nil
 public var protectDuringCalibration: Bool? = nil
 // Missing in older saved policies: retain their previous Top Up temperature guard.
 public var protectDuringTopUp: Bool? = false
 public var topUpThermalProtection: Bool { protectDuringTopUp ?? true }
 public var lowPowerMode: Bool? = nil
 public var useHardwarePercent: Bool? = nil
 public var mode: ChargeMode = .automatic
 public var pauseAtCurrent: Bool? = nil
 public var reserve = 15.0
 public var keepAwakeUntilLimit: Bool? = nil
 public var keepAwakeWithLidClosed: Bool? = nil
 public var allowDisplaySleep: Bool? = nil
 public var manualAwakeBatteryFloor: Int? = nil
 public var manualAwakeEndsOnBattery: Bool? = nil
 public var lockScreenWhenClosed: Bool? = nil
 public var stopInSleep = false
 public var stopOnQuit = false
 public var departure: Date? = nil
 public var departureTarget = 100.0
 public var estimatedPercentPerHour = 30.0
 public init() {}
 public mutating func normalize() {
  if let floor = manualAwakeBatteryFloor { manualAwakeBatteryFloor = min(95, max(5, floor)) }
  if keepAwakeWithLidClosed == true { stopInSleep = false }
  limit = min(100, max(20, limit.isFinite ? limit : 80))
  sailingWidth = min(20, max(1, sailingWidth.isFinite ? sailingWidth : 5))
  reserve = min(40, max(10, reserve.isFinite ? reserve : 15))
  maxTemperature = min(50, max(25, maxTemperature.isFinite ? maxTemperature : 35))
  departureTarget = min(100, max(20, departureTarget.isFinite ? departureTarget : 100))
  estimatedPercentPerHour = min(100, max(5, estimatedPercentPerHour.isFinite ? estimatedPercentPerHour : 30))
 }
}
public struct ChargeSample: Codable, Sendable {
 public var date: Date; public var percent: Double; public var temperature: Double?; public var connected: Bool; public var lidClosed: Bool
 public var physicalAdapterConnected: Bool?
 public var ownAdapterInhibited: Bool
 public var systemPercent: Double?
 public init(date: Date = Date(), percent: Double, temperature: Double? = nil, connected: Bool = true, lidClosed: Bool = false, physicalAdapterConnected: Bool? = nil, ownAdapterInhibited: Bool = false, systemPercent: Double? = nil) { self.physicalAdapterConnected = physicalAdapterConnected; self.ownAdapterInhibited = ownAdapterInhibited; self.systemPercent = systemPercent; self.date = date; self.percent = percent; self.temperature = temperature; self.connected = connected; self.lidClosed = lidClosed }
}
public struct Decision: Codable, Sendable {
 public var sailingHold: Bool? = nil
 public var thermalHold: Bool? = nil
 public var fullChargeHold: Bool? = nil
 public var phase: PolicyPhase? = nil
 public var action: ChargeAction; public var reason: String; public var effectiveLimit: Double
 public init(_ action: ChargeAction, _ reason: String, limit: Double) { self.action = action; self.reason = reason; effectiveLimit = limit }
}
public struct CalibrationCheckpoint: Codable, Equatable, Sendable {
 // Return after the elapsed count exceeds 3600 whole seconds.
 private static let holdMinutes = 60
 fileprivate static let holdDuration = TimeInterval(holdMinutes * 60 + 1)
 public var stage: CalibrationStage
 public var holdingSince: Date?
 public init(stage: CalibrationStage, holdingSince: Date? = nil) { self.stage = stage; self.holdingSince = holdingSince }
 public func remainingHoldMinutes(at date: Date) -> Int? {
  guard stage == .holding, let holdingSince else { return nil }
  let elapsed = date.timeIntervalSince(holdingSince)
  guard (0..<Self.holdDuration).contains(elapsed) else { return nil }
  // The extra second belongs to the transition guard, not a 61st displayed minute.
  return min(Self.holdMinutes, Int(ceil((Self.holdDuration - elapsed) / 60)))
 }
}
public struct ChargeEngine: Sendable {
 public private(set) var calibration: CalibrationStage = .idle
 public private(set) var holdingSince: Date?
 public private(set) var completedMode: ChargeMode?
 public private(set) var phase = PolicyPhase.pause
 private var nextThermalCheck: Date?
 private var previousThermalBehavior: ThermalBehavior?
 private var heatPaused = false
 private var thermalTargetPaused = false
 private var sailingPaused = true
 public private(set) var sailingCheckpoint: Bool?
 private var previousLimit: Double?
 private var targetChangeHold = false
 private var targetChangePending = false
 private var previousMode: ChargeMode = .automatic
 public init(checkpoint: CalibrationCheckpoint? = nil, sailingCheckpoint: Bool? = nil) { self.sailingCheckpoint = sailingCheckpoint; sailingPaused = sailingCheckpoint ?? true; targetChangeHold = sailingCheckpoint == true; calibration = checkpoint?.stage ?? .idle; holdingSince = checkpoint?.holdingSince; if let checkpoint, checkpoint.stage != .idle && checkpoint.stage != .complete { phase = .calibration } }
 public mutating func chargeLimitChanged() {
  sailingCheckpoint = true; sailingPaused = true; targetChangeHold = true; targetChangePending = true
  heatPaused = false; nextThermalCheck = nil; thermalTargetPaused = false
 }
 public mutating func modeChanged(to mode: ChargeMode) {
  if mode != .automatic { targetChangeHold = false; targetChangePending = false }
  if mode != .calibration { calibration = .idle; holdingSince = nil }
  guard mode != previousMode else { return }
  sailingPaused = true; previousMode = mode
  heatPaused = false; nextThermalCheck = nil; thermalTargetPaused = false
  switch mode {
  case .automatic, .paused: phase = .pause
  case .topUp: phase = .topUp
  case .discharge: phase = .discharging
  case .calibration: phase = .calibration
  }
 }
 public mutating func startChargingAtFullTarget() {
  modeChanged(to: .automatic)
  calibration = .idle; holdingSince = nil
  heatPaused = false; nextThermalCheck = nil; thermalTargetPaused = false
  sailingPaused = false; targetChangeHold = false; targetChangePending = false
  previousLimit = 100; previousMode = .automatic; phase = .charging
 }
 public var checkpoint: CalibrationCheckpoint { CalibrationCheckpoint(stage: calibration, holdingSince: holdingSince) }
 public mutating func decide(_ sample: ChargeSample, policy raw: ChargePolicy) -> Decision {
  completedMode = nil
  var p = raw; p.normalize()
  let limit = p.limit
  if let previousLimit, previousLimit != limit {
   // A changed daily target starts a new target projection, including in-band edits.
   chargeLimitChanged()
  }
  previousLimit = limit
  let thermal = p.thermalBehavior ?? .fiveMinuteWindows
  if previousThermalBehavior != thermal { heatPaused = false; nextThermalCheck = nil; thermalTargetPaused = false; previousThermalBehavior = thermal }
  let continuingThermalWindow = heatPaused && previousMode == p.mode && previousThermalBehavior == .fiveMinuteWindows && (p.thermalBehavior ?? .fiveMinuteWindows) == .fiveMinuteWindows
  var reportedPhase = phase
  defer {
   phase = reportedPhase
   // Record after the state update. Runtime Sailing uses a fractional lower bound;
   // its restart checkpoint uses whole readings and the daily, not temporary, target.
   if sample.percent.isFinite, (0...100).contains(sample.percent) {
    let wholePercent = Int(Float(sample.percent))
    let lower = max(20, Int(Float(p.limit) - Float(p.sailingWidth)))
    if wholePercent <= lower && reportedPhase != .topUp { sailingCheckpoint = false }
    else if wholePercent >= Int(Float(p.limit)) { sailingCheckpoint = true }
   }
  }
  func result(_ a: ChargeAction, _ r: String, _ l: Double? = nil, sailingHold: Bool = false, thermalHold: Bool = false, fullChargeHold: Bool = false, phase nextPhase: PolicyPhase? = nil) -> Decision {
   if let nextPhase { reportedPhase = nextPhase }
   var value = Decision(a, r, limit: l ?? limit)
   value.sailingHold = sailingHold; value.thermalHold = thermalHold; value.fullChargeHold = fullChargeHold; value.phase = reportedPhase
   return value
  }
  if p.mode != .automatic { targetChangeHold = false; targetChangePending = false }
  if p.mode != .calibration { calibration = .idle; holdingSince = nil }
  if p.mode != previousMode {
   modeChanged(to: p.mode); reportedPhase = phase
  }
  guard sample.percent.isFinite, (0...100).contains(sample.percent) else { return result(.restore, NSLocalizedString("无效电池读数，恢复系统控制", comment: "")) }
  // Cutting adapter input can make the OS report battery power. An acknowledged own cut
  // must not be mistaken for unplugging and immediately undone. The raw flag also
  // goes low during an owned cutoff, so it is not independent unplug confirmation.
  let adapterPresent = AdapterConnection.available(connected:sample.connected,rawConnected:sample.physicalAdapterConnected,ownInputInhibited:sample.ownAdapterInhibited)
  guard adapterPresent else {
   if p.mode == .topUp || p.mode == .discharge { completedMode = p.mode; reportedPhase = p.sailing ? .sailing : .pause }
   return result(.restore, NSLocalizedString("未连接电源，恢复系统控制", comment: ""))
  }
  if p.mode == .paused {
   guard p.pauseAtCurrent == true else { return result(.inhibitCharge, NSLocalizedString("已手动暂停充电", comment: ""), phase: .pause) }
   if Int(Float(sample.percent)) >= Int(Float(limit)) { return result(.inhibitCharge, NSLocalizedString("已按当前电量暂停充电", comment: ""), phase: .pause) }
   p.mode = .automatic; p.pauseAtCurrent = nil; previousMode = .automatic; completedMode = .paused
  }
  var target = p.mode == .topUp ? 100.0 : limit
  // A departure plan enabled during manual discharge takes effect after it ends.
  if p.mode != .discharge, let departure = p.departure, departure > sample.date {
   let hours = max(0, p.departureTarget - sample.percent) / p.estimatedPercentPerHour + 0.5
   if departure.timeIntervalSince(sample.date) <= hours * 3600 { target = p.departureTarget }
  }
  if targetChangePending && p.mode == .automatic {
   targetChangePending = false
   if p.automaticDischarge && Float(sample.percent) > Float(target) && sample.percent > p.reserve {
    targetChangeHold = false
    return result(.forceDischarge, NSLocalizedString("上限变更：放电至目标", comment: ""), target, phase: .discharging)
   }
  }
  if targetChangeHold && p.mode == .automatic {
   let aboveLower = Float(sample.percent) > max(Float(20), Float(target) - Float(p.sailingWidth))
   let overTarget = Int(Float(sample.percent)) > Int(Float(target))
   if p.automaticDischarge && overTarget { targetChangeHold = false }
   else if (p.sailing && aboveLower) || Int(Float(sample.percent)) >= Int(Float(target)) {
    return result(.inhibitCharge, NSLocalizedString("上限变更后保持目标区间", comment: ""), target, sailingHold: p.sailing, phase: p.sailing ? .sailing : .pause)
   } else { targetChangeHold = false }
  }
  // A confirmed five-minute wait has its own transition order. Ordinary
  // Sailing and integer target projection cannot replace that active state.
  if p.mode == .automatic && thermalTargetPaused {
   if Int(Float(sample.percent)) < Int(Float(target)) || (p.automaticDischarge && Int(Float(sample.percent)) > Int(Float(target))) {
    thermalTargetPaused = false
   } else { return result(.inhibitCharge, NSLocalizedString("热保护结束：保持目标暂停", comment: ""), target, phase: .pause) }
  }
  if continuingThermalWindow && p.mode == .automatic {
   if !p.heatProtection {
    heatPaused = false; nextThermalCheck = nil; thermalTargetPaused = true
    return result(.inhibitCharge, NSLocalizedString("已退出热保护暂停", comment: ""), target, phase: .pause)
   }
   if Float(sample.percent) < 15 {
    heatPaused = false; nextThermalCheck = nil; sailingPaused = false
    return result(.allowCharge, NSLocalizedString("热保护低电量保底：恢复充电", comment: ""), target, phase: .charging)
   }
   if Float(sample.percent) >= Float(target) {
    heatPaused = false; nextThermalCheck = nil; thermalTargetPaused = true
    return result(.inhibitCharge, NSLocalizedString("热保护结束：达到目标", comment: ""), target, phase: .pause)
   }
   guard let temperature = sample.temperature, temperature.isFinite else {
    return result(.inhibitCharge, NSLocalizedString("热保护：等待可靠温度读数", comment: ""), target, thermalHold: true, phase: .heatProtect)
   }
   if sample.date >= (nextThermalCheck ?? sample.date) {
    if temperature < p.maxTemperature {
     heatPaused = false; nextThermalCheck = nil; sailingPaused = false
     return result(.allowCharge, NSLocalizedString("热保护窗口结束：恢复充电", comment: ""), target, phase: .charging)
    }
    nextThermalCheck = sample.date.addingTimeInterval(300)
   }
   return result(.inhibitCharge, NSLocalizedString("热保护：五分钟暂停窗口", comment: ""), target, thermalHold: true, phase: .heatProtect)
  }
  // Ordinary target decisions compare whole percentages from single-precision
  // readings. Sailing's lower boundary remains a fractional comparison.
  let wholePercent = Int(Float(sample.percent))
  let wholeTarget = Int(Float(target))
  let sailingFloor = max(Float(20), Float(target) - Float(p.sailingWidth))
  if sailingPaused && p.sailing && p.mode == .automatic && wholePercent < wholeTarget && Float(sample.percent) > sailingFloor {
   return result(.inhibitCharge, NSLocalizedString("航行模式：电量处于保持区间", comment: ""), target, sailingHold: true, phase: .sailing)
  }
  let ordinaryDischargeRequested = p.mode != .calibration && (p.mode == .discharge || (p.automaticDischarge && wholePercent > wholeTarget))
  if ordinaryDischargeRequested {
   if sample.percent <= p.reserve {
    if p.mode == .discharge { completedMode = .discharge }
   } else {
    // Charging-temperature windows must not block an explicit discharge or
    // survive it as a stale charging pause when control returns to charging.
    heatPaused = false; nextThermalCheck = nil
    if wholePercent <= wholeTarget {
     if p.mode == .discharge { completedMode = .discharge }
     return result(.inhibitCharge, NSLocalizedString("已放电至目标", comment: ""), target, phase: p.sailing ? .sailing : .pause)
    }
    return result(.forceDischarge, NSLocalizedString("主动放电至目标", comment: ""), target, phase: .discharging)
   }
  }
  if p.mode == .automatic && wholeTarget < 100 && !ordinaryDischargeRequested && wholePercent >= wholeTarget {
   sailingPaused = true
   return result(.inhibitCharge, NSLocalizedString("达到充电上限", comment: ""), target, phase: p.sailing ? .sailing : .pause)
  }
  reportedPhase = p.mode == .calibration ? .calibration : p.mode == .topUp ? .topUp : .charging
  // Entry and emergency exit are separate boundaries. An existing five-minute
  // pause survives the 20% entry exemption until the battery falls below 15%.
  let thermalPercentEligible = sample.percent > 20 || (continuingThermalWindow && p.mode != .calibration && Float(sample.percent) >= 15)
  let thermalActive = p.heatProtection && thermalPercentEligible && (p.mode != .calibration || p.protectDuringCalibration == true) && (p.mode != .topUp || p.topUpThermalProtection)
  if thermalActive {
   guard let t = sample.temperature, t.isFinite else { return result(.inhibitCharge, NSLocalizedString("温度不可用，等待可靠读数", comment: ""), target) }
   switch thermal {
   case .degreeHysteresis:
    if t >= p.maxTemperature { heatPaused = true }
    if t <= p.maxTemperature - 2 { heatPaused = false }
   case .fiveMinuteWindows:
    if let check = nextThermalCheck {
     if sample.date >= check { heatPaused = t >= p.maxTemperature; nextThermalCheck = sample.date.addingTimeInterval(300) }
    } else if t >= p.maxTemperature { heatPaused = true; nextThermalCheck = sample.date.addingTimeInterval(300) }
   }
   if heatPaused { return result(.inhibitCharge, thermal == .degreeHysteresis ? NSLocalizedString("热保护：等待降温至阈值以下 2°C", comment: "") : NSLocalizedString("热保护：五分钟暂停窗口", comment: ""), target, thermalHold: true, phase: p.mode == .calibration ? .calibration : .heatProtect) }
  } else { heatPaused = false; nextThermalCheck = nil }
  if ordinaryDischargeRequested && sample.percent <= p.reserve {
   if p.mode == .discharge { completedMode = .discharge }
   let charge = wholePercent < wholeTarget
   return result(charge ? .allowCharge : .inhibitCharge, charge ? NSLocalizedString("低电量保底：停止放电并充电", comment: "") : NSLocalizedString("低电量保底：停止主动放电", comment: ""), target, phase: charge ? .charging : p.sailing ? .sailing : .pause)
  }
  if p.mode == .calibration {
   if calibration == .idle { calibration = .filling }
   // The two full-charge phases use the system reading even when the discharge
   // phases use a separately selected hardware percentage.
   let systemPercent = sample.systemPercent ?? sample.percent
   let atFullCharge = (0...100).contains(systemPercent) && Float(systemPercent) >= 100
   switch calibration {
   case .filling:
    if atFullCharge { calibration = .draining }
    return result(.allowCharge, NSLocalizedString("校准：充至满电", comment: ""), 100)
   case .holding:
    if let holdingSince, holdingSince <= sample.date {
     if sample.date.timeIntervalSince(holdingSince) >= CalibrationCheckpoint.holdDuration { calibration = .returning }
    } else if atFullCharge {
     holdingSince = sample.date
    } else {
     calibration = .refilling; holdingSince = nil
     return result(.allowCharge, NSLocalizedString("校准：重新充满电", comment: ""), 100)
    }
    return result(.allowCharge, NSLocalizedString("校准：满电保持一小时", comment: ""), 100)
   case .draining:
    if wholePercent <= 10 {
     calibration = .refilling
     return result(.allowCharge, NSLocalizedString("校准：重新充满电", comment: ""), 100)
    }
    return result(.forceDischarge, NSLocalizedString("校准：放电至 10%", comment: ""), 10)
   case .refilling:
    if atFullCharge { calibration = .holding; holdingSince = sample.date }
    return result(.allowCharge, NSLocalizedString("校准：重新充满电", comment: ""), 100)
   case .returning:
    if wholePercent <= Int(Float(limit)) { calibration = .complete; return result(.inhibitCharge, NSLocalizedString("校准完成", comment: ""), phase: p.sailing ? .sailing : .pause) }
    return result(.forceDischarge, NSLocalizedString("校准：恢复日常上限", comment: ""))
   case .complete:
    return result(sample.percent < limit ? .allowCharge : .inhibitCharge, NSLocalizedString("校准完成，日常上限控制", comment: ""), phase: sample.percent < limit ? .charging : p.sailing ? .sailing : .pause)
   case .idle: break
   }
  }
  if (p.mode == .automatic || p.mode == .topUp) && wholeTarget == 100 && wholePercent == 100 {
   sailingPaused = false
   return result(.allowCharge, NSLocalizedString("满电保持：由系统管理补电", comment: ""), target, fullChargeHold: true, phase: p.mode == .topUp ? .topUp : .charging)
  }
  let reachedTarget = p.mode == .automatic || p.mode == .discharge ? wholePercent >= wholeTarget : sample.percent >= target
  if reachedTarget { sailingPaused = true; return result(.inhibitCharge, NSLocalizedString("达到充电上限", comment: ""), target, phase: p.sailing ? .sailing : .pause) }
  sailingPaused = false
  return result(.allowCharge, target != limit ? NSLocalizedString("临时目标充电", comment: "") : NSLocalizedString("低于目标，允许充电", comment: ""), target, phase: p.mode == .topUp ? .topUp : .charging)
 }
}

public enum ScheduleAction: String, Codable, CaseIterable { case limit, topUp, pause, discharge, calibrate, automatic, lowPowerOn, lowPowerOff }
public enum RepeatRule: String, Codable, CaseIterable { case once, daily, weekdays, weekly, biweekly, monthly, yearly }
public struct ChargeSchedule: Codable, Identifiable {
 public var name: String? = nil
 public var anchorDay: Int? = nil
 public var anchorMonth: Int? = nil
 public var anchorHour: Int? = nil
 public var anchorMinute: Int? = nil
 public var anchorSecond: Int? = nil
 public var id = UUID(); public var enabled = true; public var date = Date(); public var action: ScheduleAction = .topUp; public var value = 80.0; public var repeatRule: RepeatRule = .once
 public init() {}
 public mutating func consume(now: Date, policy: inout ChargePolicy, calendar: Calendar = .current, runMissedTasks: Bool = true, pauseContext: ScheduledPauseContext? = nil) -> Bool {
  let due = consume(now: now, calendar: calendar, runMissedTasks: runMissedTasks)
  if due { _ = apply(policy: &policy, pauseContext: pauseContext) }
  return due
 }
 public mutating func consume(now: Date, calendar: Calendar = .current, runMissedTasks: Bool = true) -> Bool {
  consumeOccurrence(now: now, calendar: calendar, runMissedTasks: runMissedTasks) != nil
 }
 public mutating func consumeOccurrence(now: Date, calendar: Calendar = .current, runMissedTasks: Bool = true) -> Date? {
  guard enabled else { return nil }
  if anchorDay == nil || !(1...31).contains(anchorDay!) { anchorDay = calendar.component(.day, from: date) }
  if anchorMonth == nil || !(1...12).contains(anchorMonth!) { anchorMonth = calendar.component(.month, from: date) }
  if anchorHour == nil || !(0...23).contains(anchorHour!) { anchorHour = calendar.component(.hour, from: date) }
  if anchorMinute == nil || !(0...59).contains(anchorMinute!) { anchorMinute = calendar.component(.minute, from: date) }
  if anchorSecond == nil || !(0...59).contains(anchorSecond!) { anchorSecond = calendar.component(.second, from: date) }
  func clock(on day: Date) -> Date? {
   let start = calendar.startOfDay(for: day)
   let components = DateComponents(hour: anchorHour, minute: anchorMinute, second: anchorSecond)
   guard let next = calendar.nextDate(after: start.addingTimeInterval(-1), matching: components, matchingPolicy: .nextTimePreservingSmallerComponents, repeatedTimePolicy: .first), calendar.isDate(next, inSameDayAs: day) else { return nil }
   return next
  }
  func advancing(_ days: Int, from value: Date) -> Date? {
   guard let day = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: value)) else { return nil }
   return clock(on: day)
  }
  if repeatRule == .weekdays {
   while calendar.isDateInWeekend(date) { guard let next = advancing(1, from: date) else { enabled = false; return nil }; date = next }
  }
  guard date <= now else { return nil }
  var occurrence: Date? = runMissedTasks || now.timeIntervalSince(date) <= 15 ? date : nil
  if repeatRule == .once { enabled = false; return occurrence }
  // Jump near now for long daily/weekly backlogs, retaining the original interval phase.
  // Execute at most once; the loop then resolves the current date and weekend boundary.
  let step: Int? = repeatRule == .daily || repeatRule == .weekdays ? 1 : repeatRule == .weekly ? 7 : repeatRule == .biweekly ? 14 : nil
  if let step, let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day, days >= step {
   if let jump = advancing((days / step) * step, from: date) { date = jump }
  }
  if repeatRule == .weekdays {
   while calendar.isDateInWeekend(date) { guard let next = advancing(1, from: date) else { enabled = false; return occurrence }; date = next }
  }
  // Advance from calendar dates rather than elapsed seconds. Only one action on catch-up.
  while date <= now {
   // An older missed occurrence does not make a fresh occurrence late.
   if occurrence == nil, now.timeIntervalSince(date) <= 15 { occurrence = date }
   let next: Date?
   switch repeatRule { case .daily, .weekdays: next = advancing(1, from: date)
    case .weekly: next = advancing(7, from: date)
    case .biweekly: next = advancing(14, from: date)
    case .monthly:
     var components = calendar.dateComponents([.year, .month], from: date)
     let day = anchorDay ?? calendar.component(.day, from: date)
     components.day = 1
     var month = calendar.date(from: components)!
     var candidate: Date? = nil
     repeat {
      guard let later = calendar.date(byAdding: .month, value: 1, to: month) else { break }; month = later
      if let days = calendar.range(of: .day, in: .month, for: month), days.contains(day) {
       var c = calendar.dateComponents([.year, .month], from: month); c.day = day; c.hour = 12; candidate = calendar.date(from: c).flatMap { clock(on: $0) }
      }
     } while candidate == nil
     next = candidate
    case .yearly:
     var c = calendar.dateComponents([.year], from: date)
     let day = anchorDay ?? calendar.component(.day, from: date)
     let month = anchorMonth ?? calendar.component(.month, from: date)
     var candidate: Date? = nil
     var year = (c.year ?? calendar.component(.year, from: date)) + 1
     // Match the selected date exactly; leap-day schedules skip non-leap years.
     for _ in 0..<8 {
      c.year = year; c.month = month; c.day = day; c.hour = 12
      if let proposed = calendar.date(from: c), calendar.component(.month, from: proposed) == month, calendar.component(.day, from: proposed) == day { candidate = clock(on: proposed); break }
      year += 1
     }
     next = candidate
    case .once: next = nil }
   guard let n = next, n > date else { enabled = false; break }; date = n
   if repeatRule == .weekdays { while calendar.isDateInWeekend(date) { guard let next = advancing(1, from: date) else { enabled = false; return occurrence }; date = next } }
  }
  return occurrence
 }
}
public struct ScheduleExecution: Codable, Identifiable {
 public var id = UUID()
 public var scheduleName: String? = nil
 public var scheduleID: UUID
 public var action: ScheduleAction
 public var scheduledAt: Date
 public var executedAt: Date
 public var result: String
 public init(scheduleID: UUID, action: ScheduleAction, scheduledAt: Date, executedAt: Date = Date(), result: String, scheduleName: String? = nil) { self.scheduleName = scheduleName; self.scheduleID = scheduleID; self.action = action; self.scheduledAt = scheduledAt; self.executedAt = executedAt; self.result = result }
}
public enum CalibrationRecoveryChoice: String, Codable, CaseIterable {
 case ask, resume, cancel
}

public struct Configuration: Codable {
 public var policy = ChargePolicy(); public var schedules: [ChargeSchedule] = []; public var notifications = false; public var hardwareEnabled = false; public var historyEnabled = true
 public var calibrationCheckpoint: CalibrationCheckpoint? = nil
 public var calibrationRecoveryChoice: CalibrationRecoveryChoice? = nil
 public var sailingCheckpoint: Bool? = nil
 public var chargeLimitChangeID: UUID? = nil
 public var lastCalibration: Date? = nil
 public var scheduleHistory: [ScheduleExecution]? = nil
 public var setupCalibrationScheduleID: UUID? = nil
 public var runMissedTasks: Bool? = nil
 public var systemActionsEnabled: Bool? = nil
 // Local compensation intent, not a portable preference or a fresh opt-in.
 public var pendingOrdinaryQuitRecovery: Bool? = nil
 public var magSafeMode: MagSafeMode? = nil
 public var magSafeBlinkDischarge: Bool? = nil
 public var magSafeOffDuringSleep: Bool? = nil
 public init() {}
 public mutating func setChargeLimit(_ value: Double) {
  let old = policy.limit
  policy.limit = value; policy.normalize()
  if policy.limit != old { sailingCheckpoint = true; chargeLimitChangeID = UUID() }
 }
 public static var directory: URL {
  if let path = ProcessInfo.processInfo.environment["OPENCHARGE_DATA_DIR"], path.hasPrefix("/") { return URL(fileURLWithPath: path, isDirectory: true) }
  return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("OpenCharge") }
 public static var url: URL { directory.appendingPathComponent("configuration.json") }
 public static func load() throws -> Self { guard FileManager.default.fileExists(atPath: url.path) else { return Self() }; var value = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url)); value.policy.normalize(); if value.pendingOrdinaryQuitRecovery == true { value.hardwareEnabled = false }; return value }
 public func save() throws { try FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true); let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys]; try e.encode(self).write(to: Self.url, options: .atomic); if ProcessInfo.processInfo.environment["OPENCHARGE_DATA_DIR"] == nil { DistributedNotificationCenter.default().postNotificationName(Notification.Name("org.opencharge.configurationChanged"), object: nil) } }
}

public extension ScheduleAction {
 var displayName: String { switch self { case .limit: return NSLocalizedString("设置充电上限", comment: ""); case .topUp: return NSLocalizedString("充至满电", comment: ""); case .pause: return NSLocalizedString("暂停充电", comment: ""); case .discharge: return NSLocalizedString("放电至目标", comment: ""); case .calibrate: return NSLocalizedString("校准电池", comment: ""); case .automatic: return NSLocalizedString("恢复自动模式", comment: ""); case .lowPowerOn: return NSLocalizedString("开启低电量模式", comment: ""); case .lowPowerOff: return NSLocalizedString("关闭低电量模式", comment: "") } }
}
public extension RepeatRule {
 var displayName: String { switch self { case .once: return NSLocalizedString("不重复", comment: ""); case .daily: return NSLocalizedString("每天", comment: ""); case .weekdays: return NSLocalizedString("工作日", comment: ""); case .weekly: return NSLocalizedString("每周", comment: ""); case .biweekly: return NSLocalizedString("每两周", comment: ""); case .monthly: return NSLocalizedString("每月", comment: ""); case .yearly: return NSLocalizedString("每年", comment: "") } }
}
public extension CalibrationStage {
 var displayName: String { switch self { case .idle: return NSLocalizedString("未启动", comment: ""); case .filling: return NSLocalizedString("首次充满", comment: ""); case .draining: return NSLocalizedString("放电至10%", comment: ""); case .refilling: return NSLocalizedString("再次充满", comment: ""); case .holding: return NSLocalizedString("保持满电一小时", comment: ""); case .returning: return NSLocalizedString("恢复日常电量", comment: ""); case .complete: return NSLocalizedString("已完成", comment: "") } }
}
public extension ChargeAction {
 var displayName: String { switch self { case .allowCharge: return NSLocalizedString("允许充电", comment: ""); case .inhibitCharge: return NSLocalizedString("暂停充电", comment: ""); case .forceDischarge: return NSLocalizedString("主动放电", comment: ""); case .restore: return NSLocalizedString("恢复系统控制", comment: "") } }
}
