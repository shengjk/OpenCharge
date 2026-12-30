import AppIntents
import Foundation
import ChargeCore
import ChargeHardware

// Scripts/build-app.sh extracts these declarations into Metadata.appintents.
@available(macOS 13.0, *)
struct SetChargeLimitIntent: AppIntent {
 static var title: LocalizedStringResource = "设置 OpenCharge 充电上限"
 static var openAppWhenRun = true
 @Parameter(title: "充电上限", default: 80) var percentage: Int
 func perform() async throws -> some IntentResult {
  guard (20...100).contains(percentage) else { throw HelperError.rejected(NSLocalizedString("充电上限必须在 20–100%", comment: "")) }
  var config = try Configuration.load(); guard config.policy.mode != .calibration else { throw HelperError.rejected(NSLocalizedString("校准期间不能修改上限", comment: "")) }; config.setChargeLimit(Double(percentage)); config.setAutomationMode(.automatic); try config.save(); return .result()
 }
}
@available(macOS 13.0, *)
enum AutomationMode: String, AppEnum {
 case automatic, paused, discharge, topUp, calibration
 static var typeDisplayRepresentation: TypeDisplayRepresentation = "充电模式"
 static var caseDisplayRepresentations: [AutomationMode: DisplayRepresentation] = [.automatic: "自动", .paused: "暂停", .discharge: "放电", .topUp: "充满", .calibration: "校准"]
}
@available(macOS 13.0, *)
struct SetChargeModeIntent: AppIntent {
 static var title: LocalizedStringResource = "设置 OpenCharge 模式"
 static var openAppWhenRun = true
 @Parameter(title: "模式") var mode: AutomationMode
 func perform() async throws -> some IntentResult {
  var config = try Configuration.load(); config.setAutomationMode(ChargeMode(rawValue: mode.rawValue)!); try config.save(); return .result()
 }
}
@available(macOS 13.0, *)
struct GetBatteryPercentageIntent: AppIntent {
 static var title: LocalizedStringResource = "读取 OpenCharge 电量"
 func perform() async throws -> some IntentResult & ReturnsValue<Double> { let c = try Configuration.load(); return .result(value: try BatteryTelemetryReader.read().controlPercentage(useHardware: c.policy.useHardwarePercent ?? false)) }
}
@available(macOS 13.0, *)
struct GetBatteryTemperatureIntent: AppIntent {
 static var title: LocalizedStringResource = "读取 OpenCharge 电池温度"
 func perform() async throws -> some IntentResult & ReturnsValue<Double> { guard let temperature = try BatteryTelemetryReader.read().temperature else { throw HelperError.rejected(NSLocalizedString("温度不可用", comment: "")) }; return .result(value: temperature) }
}
@available(macOS 13.0, *)
struct GetChargeLimitIntent: AppIntent {
 static var title: LocalizedStringResource = "读取 OpenCharge 充电上限"
 func perform() async throws -> some IntentResult & ReturnsValue<Double> { .result(value: try Configuration.load().policy.limit) }
}
@available(macOS 13.0, *)
struct GetChargeStateIntent: AppIntent {
 static var title: LocalizedStringResource = "读取 OpenCharge 充电状态"
 func perform() async throws -> some IntentResult & ReturnsValue<String> {
  let reading = try BatteryTelemetryReader.read()
  return .result(value: reading.charging ? "charging" : (reading.connected ? "holding" : "discharging"))
 }
}

@available(macOS 13.0, *)
struct GetPolicyStateIntent: AppIntent {
 static var title: LocalizedStringResource = "读取 OpenCharge 应用状态"
 static var description = IntentDescription("读取运行中策略的当前状态；与电源流向不同，不执行控制操作。")
 func perform() async throws -> some IntentResult & ReturnsValue<String> {
  let phase = try await MainActor.run { try PolicyStateRuntime.read() }
  return .result(value: phase.rawValue)
 }
}

@available(macOS 13.0, *)
struct OpenChargeShortcuts: AppShortcutsProvider {
 static var appShortcuts: [AppShortcut] {
  AppShortcut(intent: SetChargeLimitIntent(), phrases: ["设置 \(.applicationName) 充电上限"], shortTitle: "设置充电上限", systemImageName: "battery.80percent")
  AppShortcut(intent: SetChargeModeIntent(), phrases: ["设置 \(.applicationName) 充电模式"], shortTitle: "设置充电模式", systemImageName: "bolt.circle")
  AppShortcut(intent: GetBatteryPercentageIntent(), phrases: ["读取 \(.applicationName) 电量"], shortTitle: "读取电量", systemImageName: "battery.100percent")
  AppShortcut(intent: GetBatteryTemperatureIntent(), phrases: ["读取 \(.applicationName) 电池温度"], shortTitle: "读取电池温度", systemImageName: "thermometer.medium")
  AppShortcut(intent: GetChargeLimitIntent(), phrases: ["读取 \(.applicationName) 充电上限"], shortTitle: "读取充电上限", systemImageName: "battery.80percent")
  AppShortcut(intent: GetChargeStateIntent(), phrases: ["读取 \(.applicationName) 充电状态"], shortTitle: "读取充电状态", systemImageName: "info.circle")
  AppShortcut(intent: EnableLowPowerModeIntent(), phrases: ["开启 \(.applicationName) 低电量模式"], shortTitle: "开启低电量模式", systemImageName: "leaf")
  AppShortcut(intent: DisableLowPowerModeIntent(), phrases: ["关闭 \(.applicationName) 低电量模式"], shortTitle: "关闭低电量模式", systemImageName: "leaf")
  AppShortcut(intent: EnableHighPowerModeIntent(), phrases: ["开启 \(.applicationName) 高功率模式"], shortTitle: "开启高功率模式", systemImageName: "bolt")
  AppShortcut(intent: DisableHighPowerModeIntent(), phrases: ["关闭 \(.applicationName) 高功率模式"], shortTitle: "关闭高功率模式", systemImageName: "bolt")
 }
}

@available(macOS 13.0, *)
struct StartChargingIntent: AppIntent {
 static var title: LocalizedStringResource = "OpenCharge 充至满电"
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult { var c = try Configuration.load(); c.setAutomationMode(.topUp); try c.save(); return .result() }
}
@available(macOS 13.0, *)
struct StopChargingIntent: AppIntent {
 static var title: LocalizedStringResource = "OpenCharge 暂停充电"
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult {
  try await MainActor.run {
   var config = try Configuration.load()
   let percent = try PauseIntentTelemetry.read().controlPercentage(useHardware: config.policy.useHardwarePercent == true)
   try PauseChargeRequest.apply(percent: percent, policy: &config.policy)
   config.calibrationCheckpoint = nil
   try config.save()
  }
  return .result()
 }
}
@available(macOS 13.0, *)
struct StartDischargeIntent: AppIntent {
 static var title: LocalizedStringResource = "OpenCharge 开始放电"
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult { var c = try Configuration.load(); c.setAutomationMode(.discharge); try c.save(); return .result() }
}
@available(macOS 13.0, *)
struct DischargeToTargetIntent: AppIntent {
 static var title: LocalizedStringResource = "OpenCharge 放电至指定电量"
 static var openAppWhenRun = true
 @Parameter(title: "目标电量") var percentage: Int
 func perform() async throws -> some IntentResult {
  try await MainActor.run {
   try Configuration.saveTargetDischarge(Double(percentage), settingsLocked: {
    UserDefaults.standard.bool(forKey: "settingsLock")
   }, read: { try PauseIntentTelemetry.read().targetDischargeSample })
  }
  return .result()
 }
}
@available(macOS 13.0, *)
struct StartCalibrationIntent: AppIntent {
 static var title: LocalizedStringResource = "OpenCharge 开始校准"
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult { var c = try Configuration.load(); c.setAutomationMode(.calibration); try c.save(); return .result() }
}


@available(macOS 13.0, *)
enum AutomationLEDColor: String, AppEnum {
 case system, off, green, orange, orangeBlinking
 static var typeDisplayRepresentation: TypeDisplayRepresentation = "MagSafe 灯光"
 static var caseDisplayRepresentations: [AutomationLEDColor: DisplayRepresentation] = [.system: "系统灯光", .off: "熄灭", .green: "绿色", .orange: "橙色", .orangeBlinking: "橙色闪烁"]
}
@available(macOS 13.0, *)
struct SetMagSafeLEDIntent: AppIntent {
 static var title: LocalizedStringResource = "设置 OpenCharge MagSafe 灯光"
 static var openAppWhenRun = true
 @Parameter(title: "灯光", default: .system) var color: AutomationLEDColor
 func perform() async throws -> some IntentResult {
  var config = try Configuration.load()
  guard let mode = MagSafeMode(rawValue: color.rawValue) else { throw HelperError.rejected(NSLocalizedString("无效灯光颜色", comment: "")) }
  config.magSafeMode = mode; try config.save(); return .result(dialog: "已保存灯光设置，请在 OpenCharge 查看应用结果。")
 }
}

@available(macOS 13.0, *)
struct EnableLowPowerModeIntent: AppIntent {
 static var title: LocalizedStringResource = "开启 OpenCharge 低电量模式"
 static var description = IntentDescription("在所有可用电源来源开启低电量模式，需要已有系统模式授权。")
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult {
  try await MainActor.run { try PowerModeIntentRuntime.perform(.enableLow) }
  return .result()
 }
}

@available(macOS 13.0, *)
struct DisableLowPowerModeIntent: AppIntent {
 static var title: LocalizedStringResource = "关闭 OpenCharge 低电量模式"
 static var description = IntentDescription("在所有可用电源来源关闭低电量模式，保留已有高功率模式。")
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult {
  try await MainActor.run { try PowerModeIntentRuntime.perform(.disableLow) }
  return .result()
 }
}

@available(macOS 13.0, *)
struct EnableHighPowerModeIntent: AppIntent {
 static var title: LocalizedStringResource = "开启 OpenCharge 高功率模式"
 static var description = IntentDescription("在所有可用电源来源开启高功率模式，需要已有授权及系统确认支持。")
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult {
  try await MainActor.run { try PowerModeIntentRuntime.perform(.enableHigh) }
  return .result()
 }
}

@available(macOS 13.0, *)
struct DisableHighPowerModeIntent: AppIntent {
 static var title: LocalizedStringResource = "关闭 OpenCharge 高功率模式"
 static var description = IntentDescription("在所有可用电源来源关闭高功率模式，保留已有低电量模式。")
 static var openAppWhenRun = true
 func perform() async throws -> some IntentResult {
  try await MainActor.run { try PowerModeIntentRuntime.perform(.disableHigh) }
  return .result()
 }
}
