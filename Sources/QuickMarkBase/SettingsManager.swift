import Foundation

public enum FileEncoding: String, Codable, CaseIterable, Identifiable {
    case utf8 = "UTF-8"
    case shiftJIS = "Shift-JIS"
    case utf16 = "UTF-16"
    
    public var id: String { self.rawValue }
    
    public var stringEncoding: String.Encoding {
        switch self {
        case .utf8: return .utf8
        case .shiftJIS: return .shiftJIS
        case .utf16: return .utf16
        }
    }
}

public enum LineEnding: String, Codable, CaseIterable, Identifiable {
    case lf = "LF (macOS/Unix)"
    case crlf = "CRLF (Windows)"
    
    public var id: String { self.rawValue }
    
    public var string: String {
        switch self {
        case .lf: return "\n"
        case .crlf: return "\r\n"
        }
    }
}

public enum CollisionStrategy: String, Codable, CaseIterable, Identifiable {
    case autoIncrement = "連番を付与 (new, new-1)"
    case skip = "スキップ (作成しない)"
    case overwrite = "上書きする"
    
    public var id: String { self.rawValue }
}

public struct Template: Codable, Identifiable, Hashable {
    public var id = UUID()
    public var name: String
    public var content: String
    
    public init(id: UUID = UUID(), name: String, content: String) {
        self.id = id
        self.name = name
        self.content = content
    }
}

public struct AppSettings: Codable {
    public var defaultExtension: String = ".md"
    public var namingRule: String = "タイムスタンプ (note-YYYYMMDD_HHMM)"
    
    public var openAfterCreation: Bool = true
    public var specificEditorURL: String = "" // Empty means default app
    
    public var encoding: FileEncoding = .utf8
    public var lineEnding: LineEnding = .lf
    public var collisionStrategy: CollisionStrategy = .autoIncrement
    
    public var showInMenuBar: Bool = true
    
    public var templates: [Template] = [
        Template(name: "Empty (空)", content: ""),
        Template(name: "Article (YAML入り)", content: "---\ntitle: \"{{fileName}}\"\ndate: {{date}}\n---\n\n# {{fileName}}\n")
    ]
    
    public init() {}
}

public class SettingsManager: ObservableObject {
    public static let shared = SettingsManager()
    
    @Published public var settings: AppSettings
    private let fileURL: URL
    
    public init() {
        let fileManager = FileManager.default
        let appSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let directoryURL = appSupportURL.appendingPathComponent("QuickMark")
        
        do {
            if !fileManager.fileExists(atPath: directoryURL.path) {
                try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
            }
        } catch {
            print("Failed to create app support directory: \(error)")
        }
        
        self.fileURL = directoryURL.appendingPathComponent("settings.json")
        
        // Load legacy settings if exist from CreateNewMD
        let legacyURL = appSupportURL.appendingPathComponent("CreateNewMD").appendingPathComponent("settings.json")
        if !fileManager.fileExists(atPath: self.fileURL.path) && fileManager.fileExists(atPath: legacyURL.path) {
            try? fileManager.copyItem(at: legacyURL, to: self.fileURL)
        }
        
        if let data = try? Data(contentsOf: self.fileURL),
           let loadedSettings = try? JSONDecoder().decode(AppSettings.self, from: data) {
            self.settings = loadedSettings
        } else {
            self.settings = AppSettings()
        }
    }
    
    public func save() {
        do {
            let data = try JSONEncoder().encode(settings)
            try data.write(to: fileURL)
            print("Settings saved securely to \(fileURL.path)")
        } catch {
            print("Failed to save settings: \(error)")
        }
    }
}
