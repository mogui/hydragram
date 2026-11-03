/// Associazione delle estensioni: the file types Hydragram registers with macOS, from the Registro dei Formati.
public struct AssociatedType: Sendable {
    /// The name shown by "Imposta Hydragram come app predefinita...".
    public let name: String
    public let extensions: [String]
    /// The imported UTI; `nil` for a system type.
    let identifier: String?
    let systemTypes: [String]
    let conformsTo: String
    let takesDoubleClick: Bool
}

public enum Associazione {
    public static let types: [AssociatedType] = [
        imported("Excalidraw", "excalidraw", ["excalidraw"], conformsTo: "public.json"),
        imported("Libreria Excalidraw", "excalidrawlib", ["excalidrawlib"], conformsTo: "public.json"),
        imported("PlantUML", "plantuml", Format.plantuml.extensions),
        imported("Mermaid", "mermaid", Format.mermaid.extensions),
        imported("D2", "d2", Format.d2.extensions),
        imported("Graphviz", "graphviz", ["gv"]),
        // `.dot` collides with Word templates: only in "Apri con".
        imported("Graphviz/Word template", "graphviz-dot", ["dot"], systemTypes: ["com.microsoft.word.dot"], takesDoubleClick: false),
        AssociatedType(
            name: "Markdown", extensions: Format.markdown.extensions, identifier: nil,
            systemTypes: ["net.daringfireball.markdown"], conformsTo: "public.plain-text", takesDoubleClick: false
        ),
    ]

    private static func imported(
        _ name: String, _ id: String, _ extensions: [String], conformsTo: String = "public.plain-text",
        systemTypes: [String] = [], takesDoubleClick: Bool = true
    ) -> AssociatedType {
        AssociatedType(
            name: name, extensions: extensions, identifier: "io.github.mogui.hydragram.\(id)",
            systemTypes: systemTypes, conformsTo: conformsTo, takesDoubleClick: takesDoubleClick
        )
    }

    /// `CFBundleDocumentTypes` and `UTImportedTypeDeclarations` of the app's Info.plist.
    public static var infoPlistEntries: [String: Any] {
        let documentTypes: [[String: Any]] = types.map { type in
            documentType(
                name: type.name, contentTypes: (type.identifier.map { [$0] } ?? []) + type.systemTypes,
                rank: type.takesDoubleClick ? "Default" : "Alternate"
            )
        } + [documentType(name: "Documento", contentTypes: ["public.data"], rank: "None")]
        let imported: [[String: Any]] = types.compactMap { type in
            type.identifier.map {
                [
                    "UTTypeIdentifier": $0,
                    "UTTypeDescription": type.name,
                    "UTTypeConformsTo": [type.conformsTo],
                    "UTTypeTagSpecification": ["public.filename-extension": type.extensions],
                ]
            }
        }
        return ["CFBundleDocumentTypes": documentTypes, "UTImportedTypeDeclarations": imported]
    }

    private static func documentType(name: String, contentTypes: [String], rank: String) -> [String: Any] {
        [
            "CFBundleTypeName": name,
            "CFBundleTypeRole": "Editor",
            "LSHandlerRank": rank,
            "LSItemContentTypes": contentTypes,
            "NSDocumentClass": "HydragramDocument",
        ]
    }
}
