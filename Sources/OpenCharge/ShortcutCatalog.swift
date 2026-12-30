import AppIntents
import AppKit
import SwiftUI

@available(macOS 13.0, *)
struct ShortcutEntry: Identifiable {
 let id: String
 let title: String
 let section: Section

 enum Section: CaseIterable {
  case readings, charging, system

  var label: String {
   switch self {
   case .readings: return NSLocalizedString("只读查询", comment: "")
   case .charging: return NSLocalizedString("充放电操作", comment: "")
   case .system: return NSLocalizedString("灯光与电源模式", comment: "")
   }
  }
 }

 private init<I: AppIntent>(_ intent: I.Type, _ section: Section) {
  id = String(describing: intent)
  title = String(localized: intent.title)
  self.section = section
 }

 static let all: [Self] = [
  Self(GetBatteryPercentageIntent.self, .readings),
  Self(GetBatteryTemperatureIntent.self, .readings),
  Self(GetChargeLimitIntent.self, .readings),
  Self(GetChargeStateIntent.self, .readings),
  Self(GetPolicyStateIntent.self, .readings),
  Self(SetChargeLimitIntent.self, .charging),
  Self(SetChargeModeIntent.self, .charging),
  Self(StartChargingIntent.self, .charging),
  Self(StopChargingIntent.self, .charging),
  Self(StartDischargeIntent.self, .charging),
  Self(DischargeToTargetIntent.self, .charging),
  Self(StartCalibrationIntent.self, .charging),
  Self(SetMagSafeLEDIntent.self, .system),
  Self(EnableLowPowerModeIntent.self, .system),
  Self(DisableLowPowerModeIntent.self, .system),
  Self(EnableHighPowerModeIntent.self, .system),
  Self(DisableHighPowerModeIntent.self, .system)
 ]

 static func matching(_ query: String) -> [Self] {
  let terms = query.split(whereSeparator: { $0.isWhitespace }).map(String.init)
  // A category such as “充放电操作” must not drown out exact discharge actions.
  let named = all.filter { entry in
   let name = entry.title.replacingOccurrences(of: "OpenCharge", with: "")
   return terms.allSatisfy { term in
    term.caseInsensitiveCompare("OpenCharge") == .orderedSame || name.localizedStandardContains(term)
   }
  }
  if !named.isEmpty { return named }
  return all.filter { entry in
   terms.allSatisfy { entry.section.label.localizedStandardContains($0) }
  }
 }
}

@available(macOS 13.0, *)
struct ShortcutCatalog: View {
 @State private var expanded = false
 @State private var search = ""
 @State private var message: String?

 var body: some View {
  Card(NSLocalizedString("快捷指令", comment: "")) {
   Text(NSLocalizedString("在「快捷指令」中新建快捷指令，搜索 OpenCharge 或粘贴动作名称。", comment: ""))
    .font(.caption).presentationSecondary().fixedSize(horizontal: false, vertical: true)
   Button(NSLocalizedString("打开快捷指令", comment: "")) {
    let app = URL(fileURLWithPath: "/System/Applications/Shortcuts.app")
    message = NSWorkspace.shared.open(app) ? nil : NSLocalizedString("无法打开快捷指令，请从「应用程序」打开。", comment: "")
   }.accessibilityIdentifier("open-system-shortcuts")
   DisclosureGroup(isExpanded: $expanded) {
    VStack(alignment: .leading, spacing: 10) {
     TextField(NSLocalizedString("搜索动作名称或分类", comment: ""), text: $search)
      .accessibilityIdentifier("shortcut-action-filter")
      .onChange(of: search) { _ in message = nil }
     let matches = ShortcutEntry.matching(search)
     if matches.isEmpty { Text(NSLocalizedString("没有找到匹配的动作", comment: "")).presentationSecondary() }
     ForEach(ShortcutEntry.Section.allCases, id: \.self) { section in
      let entries = matches.filter { $0.section == section }
      if !entries.isEmpty {
       Text(section.label).font(.subheadline.bold())
       ForEach(entries) { entry in
        HStack {
         Text(verbatim: entry.title).fixedSize(horizontal: false, vertical: true)
         Spacer()
         Button(NSLocalizedString("复制名称", comment: "")) {
          let clipboard = NSPasteboard.general
          clipboard.clearContents()
          if clipboard.setString(entry.title, forType: .string) {
           message = String.localizedStringWithFormat(NSLocalizedString("已复制：%@", comment: ""), entry.title)
          } else {
           message = NSLocalizedString("复制失败，请重试", comment: "")
          }
         }
         .accessibilityLabel(Text(String.localizedStringWithFormat(NSLocalizedString("复制动作名称：%@", comment: ""), entry.title)))
         .accessibilityIdentifier("copy-shortcut-" + entry.id)
        }
       }
      }
     }
    }.padding(.top, 8)
   } label: {
    Text(String.localizedStringWithFormat(NSLocalizedString("查看 %lld 个动作", comment: ""), Int64(ShortcutEntry.all.count)))
   }
   if let message { Text(verbatim: message).font(.caption).fixedSize(horizontal: false, vertical: true) }
  }
 }
}
