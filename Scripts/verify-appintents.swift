import Foundation
import AppKit

guard CommandLine.arguments.count == 2 || (CommandLine.arguments.count == 3 && CommandLine.arguments[2] == "--registered") else {
 fputs("Usage: swift Scripts/verify-appintents.swift OpenCharge.app [--registered]\n", stderr)
 exit(2)
}
let app = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL.resolvingSymlinksInPath()
if CommandLine.arguments.count == 3 {
 guard let selected = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "org.opencharge.app") else {
  fputs("No registered OpenCharge app. Open the intended build and retry.\n", stderr)
  exit(1)
 }
 let actual = selected.standardizedFileURL.resolvingSymlinksInPath()
 guard actual.path == app.path else {
  fputs("macOS selected \(actual.path) instead of \(app.path). Check for older copies.\n", stderr)
  exit(1)
 }
 guard let bundle = Bundle(url: actual), bundle.bundleIdentifier == "org.opencharge.app",
       let release = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
       let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
  fputs("Cannot identify the registered OpenCharge build.\n", stderr)
  exit(1)
 }
 print("macOS selected OpenCharge \(release) (\(build)) at \(actual.path)")
}
let directory = app.appendingPathComponent("Contents/Resources/Metadata.appintents")
let data = try Data(contentsOf: directory.appendingPathComponent("extract.actionsdata"))
guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      let actions = root["actions"] as? [String: Any] else {
 fputs("Malformed App Intents action table\n", stderr)
 exit(1)
}
let expected = ["SetChargeLimitIntent", "SetChargeModeIntent", "GetBatteryPercentageIntent", "GetBatteryTemperatureIntent", "GetChargeLimitIntent", "GetChargeStateIntent", "GetPolicyStateIntent", "StartChargingIntent", "StopChargingIntent", "StartDischargeIntent", "DischargeToTargetIntent", "StartCalibrationIntent", "SetMagSafeLEDIntent", "EnableLowPowerModeIntent", "DisableLowPowerModeIntent", "EnableHighPowerModeIntent", "DisableHighPowerModeIntent"]
for action in expected {
 guard let value = actions[action] as? [String: Any], value["isDiscoverable"] as? Bool == true else {
  fputs("Missing discoverable App Intent: \(action)\n", stderr); exit(1)
 }
}
guard let shortcuts = root["autoShortcuts"] as? [[String: Any]], shortcuts.count == 10,
      let provider = root["autoShortcutProviderMangledName"] as? String, !provider.isEmpty,
      let limit = actions["SetChargeLimitIntent"] as? [String: Any],
      let limitParameters = limit["parameters"] as? [[String: Any]], limitParameters.first?["name"] as? String == "percentage",
      let target = actions["DischargeToTargetIntent"] as? [String: Any],
      let targetParameters = target["parameters"] as? [[String: Any]], targetParameters.count == 1,
      targetParameters.first?["name"] as? String == "percentage",
      let mode = actions["SetChargeModeIntent"] as? [String: Any],
      let modeParameters = mode["parameters"] as? [[String: Any]], modeParameters.first?["name"] as? String == "mode",
      let led = actions["SetMagSafeLEDIntent"] as? [String: Any],
      let ledParameters = led["parameters"] as? [[String: Any]], ledParameters.first?["name"] as? String == "color" else {
 fputs("App Shortcuts provider or parameter metadata is incomplete\n", stderr); exit(1)
}
// Both setters use Int. Check the emitted type against the existing limit
// setter rather than depending on the processor's numeric primitive IDs.
guard let parameter = targetParameters.first, parameter["isOptional"] as? Bool == false,
      let details = parameter["typeSpecificMetadata"] as? [Any],
      !details.contains(where: { $0 as? String == "LNValueTypeSpecificMetadataKeyDefaultValue" }),
      parameter["defaultValue"] == nil, target["openAppWhenRun"] as? Bool == true,
      let targetType = parameter["valueType"] as? NSDictionary, targetType.count > 0,
      let limitType = limitParameters.first?["valueType"] as? NSDictionary, targetType == limitType,
      let title = (target["title"] as? [String: Any])?["key"] as? String,
      let label = (parameter["title"] as? [String: Any])?["key"] as? String,
      title == "OpenCharge 放电至指定电量", label == "目标电量" else {
 fputs("Discharge target must open the app and require one explicit integer percentage\n", stderr)
 exit(1)
}
for language in ["en", "zh-Hans"] {
 let table = app.appendingPathComponent("Contents/Resources/\(language).lproj/Localizable.strings")
 let strings = try PropertyListSerialization.propertyList(from: Data(contentsOf: table), format: nil) as? [String: String]
 var localizedActions = Set<String>()
 for identifier in expected {
  guard let action = actions[identifier] as? [String: Any],
        let key = (action["title"] as? [String: Any])?["key"] as? String,
        let name = strings?[key], !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
        localizedActions.insert(name).inserted else {
   fputs("Missing or duplicate Shortcuts action title: \(identifier) in \(language)\n", stderr)
   exit(1)
  }
 }
 guard let actionName = strings?[title], !actionName.isEmpty,
       let parameterName = strings?[label], !parameterName.isEmpty else {
  fputs("Missing discharge action title or target label for \(language)\n", stderr)
  exit(1)
 }
 print("Verified \(language): \(actionName) / \(parameterName)")
}
for name in ["EnableLowPowerModeIntent", "DisableLowPowerModeIntent", "EnableHighPowerModeIntent", "DisableHighPowerModeIntent"] {
 guard let action = actions[name] as? [String:Any],
       let parameters = action["parameters"] as? [[String:Any]], parameters.isEmpty else {
  fputs("Power-mode Shortcut parameters differ from the fixed action contract\n", stderr); exit(1)
 }
}
let expectedShortcuts: Set<String> = ["SetChargeLimitIntent", "SetChargeModeIntent", "GetBatteryPercentageIntent", "GetBatteryTemperatureIntent", "GetChargeLimitIntent", "GetChargeStateIntent", "EnableLowPowerModeIntent", "DisableLowPowerModeIntent", "EnableHighPowerModeIntent", "DisableHighPowerModeIntent"]
guard Set(shortcuts.compactMap { $0["actionIdentifier"] as? String }) == expectedShortcuts else {
 fputs("App Shortcuts action identities differ from the declared catalog\n", stderr); exit(1)
}
let version = try JSONSerialization.jsonObject(with: Data(contentsOf: directory.appendingPathComponent("version.json")))
func commandOutput(_ path: String, _ arguments: [String]) throws -> String {
 let process = Process(), pipe = Pipe()
 process.executableURL = URL(fileURLWithPath:path); process.arguments = arguments; process.standardOutput = pipe
 try process.run()
 let output = String(decoding:pipe.fileHandleForReading.readDataToEndOfFile(),as:UTF8.self)
 process.waitUntilExit()
 guard process.terminationStatus == 0 else { throw CocoaError(.fileReadCorruptFile) }
 return output
}
let binary = app.appendingPathComponent("Contents/MacOS/OpenCharge").path
let architectures = try commandOutput("/usr/bin/lipo", ["-archs",binary]).split(whereSeparator: \.isWhitespace)
let loads = try commandOutput("/usr/bin/otool", ["-arch","all","-l",binary])
for name in ["AppIntents", "Charts", "Accessibility"] {
 let frameworkLoads = loads.components(separatedBy: "Load command ").filter { $0.contains("/" + name + ".framework/") }
 guard !architectures.isEmpty, frameworkLoads.count == architectures.count,
       frameworkLoads.allSatisfy({ $0.contains("LC_LOAD_WEAK_DYLIB") }) else {
  fputs("\(name) framework must load weakly in every architecture\n", stderr); exit(1)
 }
 print("Verified weak \(name) framework loading in \(frameworkLoads.count) architecture slice(s)")
}
print("Verified \(expected.count) discoverable intent declarations, 10 App Shortcuts and setter parameters; metadata version \(version)")
print("Metadata validation does not establish runtime indexing by Shortcuts.")
