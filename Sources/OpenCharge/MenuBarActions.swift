import Foundation
import Combine
import ChargeCore

struct AppIconVisibility: Equatable {
 let menuBar: Bool
 let dock: Bool

 init(defaults: UserDefaults) {
  dock = defaults.object(forKey: "showDockIcon") as? Bool ?? true
  // Prefer the menu when imported or managed preferences hide both entry points.
  menuBar = !dock || (defaults.object(forKey: "showMenuBarIcon") as? Bool ?? true)
 }
}

@MainActor final class MenuBarActionPreferences: ObservableObject {
 private var reloading = false
 private let defaults: UserDefaults
 @Published var rightClick: MenuBarRightClickAction {
  didSet { guard !reloading else { return }; defaults.set(rightClick.rawValue, forKey: "menuRightClickAction") }
 }
 @Published private(set) var visibility: AppIconVisibility
 func setMenuBarVisible(_ visible: Bool) {
  setVisibility(visible, key: "showMenuBarIcon", fallback: "showDockIcon")
 }
 func setDockVisible(_ visible: Bool) {
  setVisibility(visible, key: "showDockIcon", fallback: "showMenuBarIcon")
 }
 private func setVisibility(_ visible: Bool, key: String, fallback: String) {
  guard !defaults.objectIsForced(forKey: key) else { return }
  if !visible, defaults.object(forKey: fallback) as? Bool == false {
   guard !defaults.objectIsForced(forKey: fallback) else { return }
   defaults.set(true, forKey: fallback)
  }
  defaults.set(visible, forKey: key)
  visibility = AppIconVisibility(defaults: defaults)
 }
 func reloadAfterReset() {
  visibility = AppIconVisibility(defaults: defaults)
  reloading = true
  rightClick = MenuBarRightClickAction.stored(defaults.string(forKey:"menuRightClickAction"))
  reloading = false
 }
 init(defaults: UserDefaults = .standard) {
  self.defaults = defaults
  visibility = AppIconVisibility(defaults: defaults)
  rightClick = MenuBarRightClickAction.stored(defaults.string(forKey: "menuRightClickAction"))
 }
}
enum StatusItemClick { case primary, secondary, programmatic }
@MainActor enum StatusItemActionRouter {
 static func route(_ click: StatusItemClick, preference: MenuBarRightClickAction,
                   togglePopover: () -> Void, closePopover: () -> Void,
                   openSettings: () -> Void, toggleCharging: () -> Void, toggleLowPower: () -> Void) {
  guard click == .secondary else { togglePopover(); return }
  switch preference {
  case .popover: togglePopover()
  case .settings: closePopover(); openSettings()
  case .toggleCharging: toggleCharging()
  case .toggleLowPower: toggleLowPower()
  }
 }
}
