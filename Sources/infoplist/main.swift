import Foundation
import HydragramCore

// Writes the Associazione delle estensioni into the Info.plist given as argument.
let url = URL(fileURLWithPath: CommandLine.arguments[1])
var plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as! [String: Any]
plist.merge(Associazione.infoPlistEntries) { $1 }
try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0).write(to: url)
