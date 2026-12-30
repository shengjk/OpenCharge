import Foundation

private struct TargetDischargeError: LocalizedError {
 let errorDescription: String?
 init(_ message: String) { errorDescription = message }
}

public extension Configuration {
 /// A telemetry request can outlive a change to hardware opt-in or the reserve.
 /// Always validate against the latest saved policy before staging the request.
 static func saveTargetDischarge(_ target: Double, settingsLocked: () -> Bool,
    read: () throws -> (connected: Bool, system: Double, hardware: Double?)) throws {
  let initial = try Configuration.load()
  try initial.validateTargetDischarge(target, calibrationPending: initial.calibrationCheckpoint != nil, settingsLocked: settingsLocked())
  let sample = try read()
  let latest = try Configuration.load()
  let next = try latest.requestingTargetDischarge(target, calibrationPending: latest.calibrationCheckpoint != nil,
                                                 settingsLocked: settingsLocked()) { sample }
  try next.save()
 }

 /// Validate before reading live telemetry, then stage both policy changes for one save.
 func requestingTargetDischarge(_ target: Double, calibrationPending: Bool = false, settingsLocked: Bool,
   read: () throws -> (connected: Bool, system: Double, hardware: Double?)) throws -> Configuration {
  try validateTargetDischarge(target, calibrationPending: calibrationPending, settingsLocked: settingsLocked)
  let sample = try read()
  guard sample.connected else { throw TargetDischargeError(NSLocalizedString("请连接电源后开始此操作",comment:"")) }
  guard let percent = policy.useHardwarePercent == true ? sample.hardware : sample.system,
     percent.isFinite, (0...100).contains(percent) else { throw TargetDischargeError(NSLocalizedString("电量不可读，无法开始放电",comment:"")) }
  guard Int(Float(target)) < Int(Float(percent)) else { throw TargetDischargeError(NSLocalizedString("放电目标必须低于当前电量",comment:"")) }
  var next = self
  next.setChargeLimit(target)
  next.setAutomationMode(.discharge)
  return next
 }

 private func validateTargetDischarge(_ target: Double, calibrationPending: Bool, settingsLocked: Bool) throws {
  guard !settingsLocked else { throw TargetDischargeError(NSLocalizedString("充电设置已锁定，请联系管理员调整配置", comment: "")) }
  guard hardwareEnabled else { throw TargetDischargeError(NSLocalizedString("请先在设置中开启硬件控制，再开始放电",comment:"")) }
  guard policy.mode != .calibration, !calibrationPending else { throw TargetDischargeError(NSLocalizedString("请先结束校准，再开始手动放电",comment:"")) }
  guard !policy.automaticDischarge else { throw TargetDischargeError(NSLocalizedString("请先关闭自动放电，再开始手动放电",comment:"")) }
  guard target.isFinite, (20...100).contains(target), target.rounded(.towardZero) == target else { throw TargetDischargeError(NSLocalizedString("放电目标必须是 20–100% 的整数",comment:"")) }
  guard target >= policy.reserve else { throw TargetDischargeError(NSLocalizedString("放电目标不能低于主动放电保底，请先调整保底设置",comment:"")) }
 }
}
