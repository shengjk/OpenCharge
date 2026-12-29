import AppKit
import Combine
import SwiftUI
import ChargeHardware

/// Owns the real status item and its anchored popover, including dismissal.
@MainActor final class MenuBarController: NSObject, NSPopoverDelegate {
 private let model: ChargeModel
 private let item: NSStatusItem
 private let popover = NSPopover()
 private var subscriptions = Set<AnyCancellable>()
 private var renderCache = MenuBarRenderCache()
 private var preferencesObserver: NSObjectProtocol?
 private var powerObserver: NSObjectProtocol?
 private var appearanceObservation: NSKeyValueObservation?

 init(model: ChargeModel) {
  self.model = model
  item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  super.init()
  model.menuBarActions.$visibility.removeDuplicates().sink { [weak self] visibility in
   self?.applyVisibility(visibility)
   self?.updateLabel()
  }.store(in: &subscriptions)
  popover.behavior = .transient
  popover.delegate = self
  popover.contentViewController = NSHostingController(rootView: MenuView(consumer: .statusItem, dismiss: { [weak self] in self?.close() }).environmentObject(model))
  item.button?.target = self
  item.button?.action = #selector(handleStatusClick(_:))
  item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
  model.$reading.combineLatest(model.$decision, model.$config).receive(on: RunLoop.main).sink { [weak self] _ in
   MainActor.assumeIsolated { self?.updateLabel() }
  }.store(in: &subscriptions)
  preferencesObserver = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
   MainActor.assumeIsolated { self?.updateLabel() }
  }
  if let notification = LowPowerObservation.changeNotification {
   powerObserver = NotificationCenter.default.addObserver(forName: notification, object: nil, queue: .main) { [weak self] _ in
    MainActor.assumeIsolated { self?.updateLabel() }
   }
  }
  // Status-button snapshots can invalidate their own appearance; observe the app instead.
  appearanceObservation = NSApplication.shared.observe(\.effectiveAppearance, options: [.old, .new]) { [weak self] _, change in
   guard change.oldValue?.name != change.newValue?.name else { return }
   DispatchQueue.main.async { self?.updateLabel() }
  }
  model.openStatusPopoverEditor = { [weak self] in self?.openEditor() }
  updateLabel()
 }

 var isStatusItemVisible: Bool { item.isVisible }

 private func applyVisibility(_ visibility: AppIconVisibility) {
  // Establish the replacement entry point before removing the other one.
  if visibility.menuBar { item.isVisible = true }
  let policy: NSApplication.ActivationPolicy = visibility.dock ? .regular : .accessory
  if NSApp.activationPolicy() != policy { NSApp.setActivationPolicy(policy) }
  guard !visibility.menuBar, NSApp.activationPolicy() == .regular else {
   item.isVisible = true
   return
  }
  close()
  item.isVisible = false
 }

 private func updateLabel() {
  guard item.isVisible else { return }
  guard let button = item.button else { return }
  let display = UserDefaults.standard.string(forKey: "menuDisplay") ?? "status"
  let defaults = UserDefaults.standard
  let label = MenuBarLabel(display: display, reading: model.reading,
   style: defaults.string(forKey: "menuIconStyle") ?? "status",
   lowPower: LowPowerObservation.current,
   tintLowPower: defaults.bool(forKey: "menuTintLowPower"),
   fullChargeHold: model.config.hardwareEnabled && model.decision.fullChargeHold == true)
  if renderCache.needsRender(label, appearance: button.effectiveAppearance.name.rawValue) {
   button.effectiveAppearance.performAsCurrentDrawingAppearance {
    button.image = MenuBarIconRenderer.image(for: label)
   }
   button.imagePosition = .imageLeading
   button.title = label.text
   button.setAccessibilityLabel(label.accessibilityText)
  }
  let tooltip = "\(label.accessibilityText) · \(model.decision.reason)"
  if button.toolTip != tooltip { button.toolTip = tooltip }
 }

 @objc func togglePopover(_ sender: Any? = nil) {
  guard isStatusItemVisible else { model.openPopoverPreview(); return }
  if popover.isShown { popover.performClose(sender); return }
  showPopover()
 }
 @objc private func handleStatusClick(_ sender: Any?) {
  let click: StatusItemClick = NSApp.currentEvent?.type == .rightMouseUp ? .secondary : .primary
  routeClick(click, sender: sender)
 }
 private func routeClick(_ click: StatusItemClick, sender: Any? = nil) {
  StatusItemActionRouter.route(click, preference: model.menuBarActions.rightClick,
   togglePopover: { self.togglePopover(sender) }, closePopover: { self.close() },
   openSettings: { self.model.openSettingsPage() }, toggleCharging: { self.model.toggleChargingFromMenu() },
   toggleLowPower: { self.model.toggleLowPowerFromMenu() })
 }
 func openEditor() {
  guard isStatusItemVisible else {
   model.openPopoverPreview()
   model.popoverPreferences.setEditing(true, consumer: .preview)
   return
  }
  model.popoverPreferences.setEditing(true, consumer: .statusItem)
  if popover.isShown { popover.contentViewController?.view.window?.makeKey(); return }
  showPopover()
 }
 private func showPopover() {
  guard item.isVisible, let button = item.button else { return }
  NSApp.activate(ignoringOtherApps: true)
  popover.animates = model.popoverPreferences.animationsEnabled && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
  popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
  popover.contentViewController?.view.window?.makeKey()
 }
 func clickStatusItem() { routeClick(.programmatic) }

 func popoverDidShow(_ notification: Notification) {
  if let window = popover.contentViewController?.view.window {
   window.identifier = NSUserInterfaceItemIdentifier("OpenChargeStatusPopover")
   window.title = NSLocalizedString("OpenCharge · 菜单栏弹窗", comment: "")
  }
  model.setPopoverVisible(true, consumer: .statusItem)
 }
 func popoverDidClose(_ notification: Notification) {
  model.setPopoverVisible(false, consumer: .statusItem)
  model.popoverPreferences.setEditing(false, consumer: .statusItem)
 }
 func popoverShouldClose(_ popover: NSPopover) -> Bool { return !model.popoverPreferences.dragging }
 func close() {
  popover.close(); model.setPopoverVisible(false, consumer: .statusItem)
  model.popoverPreferences.setEditing(false, consumer: .statusItem)
 }
 deinit {
  if let preferencesObserver { NotificationCenter.default.removeObserver(preferencesObserver) }
  if let powerObserver { NotificationCenter.default.removeObserver(powerObserver) }
 }
}
