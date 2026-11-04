import Foundation

/// The Italian `testo` in the language of the Mac: Italian is the key, `en.lproj/Localizable.strings` of the app holds English.
public func loc(_ testo: String) -> String {
    Bundle.main.localizedString(forKey: testo, value: testo, table: nil)
}

/// `loc` of a format string with `%@` placeholders.
public func loc(_ formato: String, _ argomenti: CVarArg...) -> String {
    String(format: loc(formato), arguments: argomenti)
}
