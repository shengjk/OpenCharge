import SwiftUI
import AppKit

@available(macOS 13.0, *)
@MainActor func shortcutCatalogChecks() {
 let entries = ShortcutEntry.all
 precondition(entries.count == 17 && Set(entries.map(\.id)).count == entries.count)
 precondition(Set(entries.map(\.title)).count == entries.count)
 precondition(entries.filter { $0.section == .readings }.count == 5)
 precondition(entries.filter { $0.section == .charging }.count == 7)
 precondition(entries.filter { $0.section == .system }.count == 5)
 precondition(ShortcutEntry.matching("   ").count == entries.count)
 precondition(ShortcutEntry.matching("OpenCharge").count == 17)
 let query = entries[0].title.contains("读取") ? "放电" : "discharg"
 precondition(Set(ShortcutEntry.matching(query).map(\.id)) == ["StartDischargeIntent", "DischargeToTargetIntent"])
 precondition(ShortcutEntry.matching("mAgSaFe").map(\.id) == ["SetMagSafeLEDIntent"])
 precondition(ShortcutEntry.matching("undefined-action-9000").isEmpty)
 let target = entries.first { $0.id == "DischargeToTargetIntent" }!
 precondition(ShortcutEntry.matching(target.title).contains { $0.id == target.id })
 precondition(ShortcutEntry.matching(ShortcutEntry.Section.readings.label).count == 5)
 let clipboard = NSPasteboard.general.changeCount
 let host = NSHostingView(rootView: ShortcutCatalog())
 host.frame = NSRect(x: 0, y: 0, width: 410, height: 280)
 host.layoutSubtreeIfNeeded()
 precondition(host.fittingSize.height.isFinite && host.fittingSize.height > 0)
 precondition(NSPasteboard.general.changeCount == clipboard)
 print("PASS Shortcuts catalog: unique localized titles, read/control groups, case-insensitive lookup and passive mount")
}
