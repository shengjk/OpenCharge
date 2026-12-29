import Foundation
import IOKit.ps

/// Kept separate from BatteryReading, which is archived and exported.
public enum PowerComponent: Sendable {
 case battery, adapter

 public func readSerial() -> String? {
  guard let properties = try? registryProperties("AppleSmartBattery") else { return nil }
  return serial(in: properties)
 }

 public func serial(in properties: [String: Any]) -> String? {
  switch self {
  case .battery:
   guard (properties["BatteryInstalled"] as? NSNumber)?.boolValue != false else { return nil }
   return Self.identifier(properties["Serial"]) ?? Self.identifier(properties["BatterySerialNumber"])
  case .adapter:
   guard (properties["ExternalConnected"] as? NSNumber)?.boolValue == true,
         (properties["AppleRawExternalConnected"] as? NSNumber)?.boolValue != false,
         let adapter = properties["AdapterDetails"] as? [String: Any] else { return nil }
   return Self.identifier(adapter["SerialString"]) ?? Self.identifier(adapter[kIOPSPowerAdapterSerialNumberKey])
  }
 }

 private static func identifier(_ value: Any?) -> String? {
  if let numeric = value as? NSNumber {
   guard CFGetTypeID(numeric) != CFBooleanGetTypeID(),
         ["c","s","i","l","q","C","S","I","L","Q"].contains(String(cString: numeric.objCType)),
         numeric.compare(0) == .orderedDescending else { return nil }
   return numeric.stringValue
  }
  guard let string = value as? String else { return nil }
  let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
  guard (1...128).contains(trimmed.utf8.count),
        trimmed.utf8.allSatisfy({ (33...126).contains($0) }),
        !trimmed.allSatisfy({ $0 == "0" }),
        !["unknown","n/a","none","null","(null)","-"].contains(trimmed.lowercased()) else { return nil }
  return trimmed
 }
}
