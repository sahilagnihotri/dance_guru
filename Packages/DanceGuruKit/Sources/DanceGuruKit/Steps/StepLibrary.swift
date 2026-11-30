import Foundation

public enum StepLibraryError: Error, Equatable {
    case unsupportedSchema(Int)
    case missingResources
    case invalidFile(name: String, reason: String)
}

/// Loads step JSON. The bundled files live in Resources/steps/<style>/<id>.json.
public enum StepLibrary {
    public static let schemaVersion = 1

    private struct VersionProbe: Decodable { let schemaVersion: Int }

    private static func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }

    public static func decode(_ data: Data) throws -> Step {
        let probe = try decoder().decode(VersionProbe.self, from: data)
        guard probe.schemaVersion == schemaVersion else {
            throw StepLibraryError.unsupportedSchema(probe.schemaVersion)
        }
        return try decoder().decode(Step.self, from: data)
    }

    static func bundledFileURLs() throws -> [URL] {
        guard let root = Bundle.module.url(forResource: "steps", withExtension: nil) else {
            throw StepLibraryError.missingResources
        }
        let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
        let urls = (walker?.allObjects as? [URL] ?? []).filter { $0.pathExtension == "json" }
        return urls.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// File names without extension, sorted.
    public static func bundledFileNames() throws -> [String] {
        try bundledFileURLs().map { $0.deletingPathExtension().lastPathComponent }
    }

    /// Every bundled step, sorted by id. A bad file throws, naming the file.
    public static func loadBundled() throws -> [Step] {
        try bundledFileURLs().map { url in
            let name = url.lastPathComponent
            do {
                return try decode(Data(contentsOf: url))
            } catch let error as StepLibraryError {
                throw error == .missingResources ? error : StepLibraryError.invalidFile(name: name, reason: "\(error)")
            } catch {
                throw StepLibraryError.invalidFile(name: name, reason: "\(error)")
            }
        }
        .sorted { $0.id < $1.id }
    }
}
