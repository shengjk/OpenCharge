import SwiftUI
import AppKit
import Combine
import ChargeHardware

/// Short-lived presentation only. A detached or replaced adapter needs a fresh request.
struct SerialDisclosure {
 private(set) var value: String?
 private(set) var deadline: Date?

 mutating func toggle(now: Date, read: () -> String?) {
  guard deadline == nil else { hide(); return }
  value = read()
  deadline = now.addingTimeInterval(30)
 }

 mutating func verify(now: Date, read: () -> String?) {
  guard let deadline else { return }
  guard now < deadline, now >= deadline.addingTimeInterval(-30) else { hide(); return }
  if let value, read() != value { hide() }
 }

 mutating func hide() {
  value = nil
  deadline = nil
 }
}

struct ComponentSerialRow: View {
 let component: PowerComponent
 let sampleDate: Date?
 let focused: Bool
 @State private var disclosure = SerialDisclosure()

 private var label: String {
  switch component {
  case .battery: return NSLocalizedString("电池序列号", comment: "")
  case .adapter: return NSLocalizedString("电源适配器序列号", comment: "")
  }
 }

 var body: some View {
  VStack(alignment: .leading, spacing: 6) {
   HStack {
    Text(label).font(.callout)
    Spacer()
    Button {
     disclosure.toggle(now: Date(), read: component.readSerial)
     if let deadline = disclosure.deadline {
      // Capture only the state handle and this request's expiry, never the displayed value.
      let state = $disclosure
      DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
       if state.wrappedValue.deadline == deadline { state.wrappedValue.hide() }
      }
     }
    } label: {
     Text(disclosure.deadline == nil ? NSLocalizedString("显示序列号", comment: "") : NSLocalizedString("隐藏序列号", comment: ""))
    }.disabled(!focused)
   }
   if disclosure.deadline != nil {
    Group {
     if let value = disclosure.value {
      SelectableStatusText(text: value)
     } else {
      Text(NSLocalizedString("设备未提供可用的序列号", comment: "")).font(.caption).presentationSecondary()
     }
    }
    .onChange(of: sampleDate) { _ in disclosure.verify(now: Date(), read: component.readSerial) }
   }
  }
  .onChange(of: focused) { if !$0 { disclosure.hide() } }
  .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in disclosure.hide() }
  .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.willSleepNotification)) { _ in disclosure.hide() }
  .onDisappear { disclosure.hide() }
 }
}
