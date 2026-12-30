import SwiftUI
import ChargeCore

struct DischargeTargetDraft {
 var text: String

 var target: Int? {
  let digits = text.trimmingCharacters(in: .whitespacesAndNewlines)
  guard (2...3).contains(digits.utf8.count), digits.utf8.allSatisfy({ (48...57).contains($0) }),
        let value = Int(digits), (20...100).contains(value) else { return nil }
  return value
 }

 func minimum(reserve: Double) -> Int {
  guard reserve.isFinite, (10...40).contains(reserve) else { return 40 }
  return max(20, Int(reserve.rounded(.up)))
 }

 func remaining(system: Double?, hardware: Double?, useHardware: Bool) -> Int? {
  guard let value = useHardware ? hardware : system, value.isFinite, (0...100).contains(value),
        let target else { return nil }
  // Match the integer bins used by the engine and the fresh start check.
  return max(0, Int(Float(value)) - target)
 }
}

struct TargetDischargeCard: View {
 @ObservedObject var model: ChargeModel
 private var m: ChargeModel { model }
 @State private var draft = DischargeTargetDraft(text: "80")

 private var minimum: Int { draft.minimum(reserve: m.config.policy.reserve) }
 private func resetDraft() {
  draft.text = String(max(minimum, Int(m.config.policy.limit)))
 }
 private var active: Bool { m.config.policy.mode == .discharge }
 private var preview: DischargeTargetDraft {
  active || m.config.policy.automaticDischarge ? DischargeTargetDraft(text: String(Int(m.config.policy.limit))) : draft
 }
 private var remaining: Int? {
  preview.remaining(system: m.reading?.percent, hardware: m.reading?.hardwarePercent,
                    useHardware: m.config.policy.useHardwarePercent == true)
 }
 private var validation: String? {
  guard let target = draft.target else { return NSLocalizedString("放电目标必须是 20–100% 的整数",comment:"") }
  guard target >= minimum else { return NSLocalizedString("放电目标不能低于主动放电保底，请先调整保底设置",comment:"") }
  if remaining == 0 { return NSLocalizedString("放电目标必须低于当前电量",comment:"") }
  return nil
 }
 var body: some View {
  Card(NSLocalizedString("放电至指定电量", comment: "")) {
   if m.showsManualDischargeControls {
    if active {
     Text(String.localizedStringWithFormat(NSLocalizedString("手动放电目标：%lld%%",comment:""),Int64(m.config.policy.limit))).font(.caption)
     Button(NSLocalizedString("停止放电",comment:"")) { m.stopTargetDischargeFromGUI() }.accessibilityIdentifier("stop-target-discharge").disabled(m.settingsLocked)
    } else {
     HStack {
      Text(NSLocalizedString("目标电量", comment: ""))
      TextField(String(minimum) + "–100", text: $draft.text)
       .frame(width: 58)
       .accessibilityLabel(Text(NSLocalizedString("目标电量", comment: "")))
       .accessibilityIdentifier("discharge-target-input")
      Text("%")
      Stepper(value: Binding(get: { max(minimum, draft.target ?? minimum) },
                             set: { draft.text = String($0) }), in: minimum...100) {
       Text(NSLocalizedString("目标电量", comment: ""))
      }.labelsHidden().accessibilityIdentifier("discharge-target-stepper")
     }
     .disabled(m.settingsLocked)
     .onAppear { resetDraft() }
     .onChange(of: m.config.policy.limit) { _ in resetDraft() }
     Text(NSLocalizedString("与日常充电上限共用目标；调整这里的数值不会立即放电，点击开始后才应用。",comment:"")).font(.caption).presentationSecondary()
     if let validation { Text(validation).font(.caption).foregroundColor(.orange) }
     Button(draft.target.map { String.localizedStringWithFormat(NSLocalizedString("放电至 %lld%%",comment:""),Int64($0)) } ?? NSLocalizedString("开始放电",comment:"")) {
      guard let target = draft.target, validation == nil else { return }
      m.startTargetDischargeFromGUI(Double(target))
     }
     .accessibilityIdentifier("start-target-discharge")
     .disabled(validation != nil || !m.config.hardwareEnabled || m.settingsLocked || m.config.policy.mode == .calibration || m.calibrationPending)
    }
   }
   let source = m.config.policy.useHardwarePercent == true ? NSLocalizedString("硬件电量", comment: "") : "macOS"
   if preview.target != nil {
    if let points = remaining {
     Text(String.localizedStringWithFormat(NSLocalizedString("按 %@ 判断 · 距离目标还需下降 %lld 个百分点", comment: ""), source, Int64(points))).font(.caption).presentationSecondary()
    } else {
     Text(String.localizedStringWithFormat(NSLocalizedString("等待 %@ 读数", comment: ""), source)).font(.caption).presentationSecondary()
    }
   }
   if !active && !m.config.hardwareEnabled { Text(NSLocalizedString("请先在设置中开启硬件控制，再开始放电",comment:"")).font(.caption).presentationSecondary() }
   if !m.config.policy.automaticDischarge && (m.config.policy.mode == .calibration || m.calibrationPending) { Text(NSLocalizedString("请先结束校准，再开始手动放电",comment:"")).font(.caption).presentationSecondary() }
   if !active && !m.config.policy.automaticDischarge && m.config.policy.departure != nil { Text(NSLocalizedString("开始手动放电会关闭出行充电计划，避免计划改变本次目标。",comment:"")).font(.caption).presentationSecondary() }
   Text(NSLocalizedString("接电时使用电池供电，降至目标后停止主动放电；放电速度取决于电脑耗电。",comment:"")).font(.caption).presentationSecondary()
   Divider()
   Toggle(NSLocalizedString("高于上限时自动放电", comment: ""), isOn: m.chargeSetting(\.automaticDischarge)).disabled(m.settingsLocked)
   if active {
    Text(NSLocalizedString("停止手动放电后进入暂停模式。", comment: "")).font(.caption).presentationSecondary()
   } else if m.config.policy.automaticDischarge {
    Text(String.localizedStringWithFormat(NSLocalizedString("自动放电目标：%lld%%", comment: ""), Int64(m.config.policy.limit))).font(.caption)
     .accessibilityIdentifier("automatic-discharge-target")
    Text(NSLocalizedString("开启自动放电后隐藏手动按钮。需要停止自动放电时，请把充电上限提高到当前电量或更高；校准期间自动放电暂停。", comment: "")).font(.caption).presentationSecondary()
   } else {
    Text(NSLocalizedString("自动放电开启时按日常上限运行；关闭后可使用上方手动按钮。",comment:"")).font(.caption).presentationSecondary()
   }
  }
 }
}
