import Foundation
import ArgumentParser
import AppKit
import UserNotifications
import QuickMarkBase

@main
struct QuickMarkCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "quickmark",
        abstract: "Creates a new markdown or text file and opens it in your default editor."
    )
    
    @Option(name: .shortAndLong, help: "The directory path where the file will be created. Defaults to current directory.")
    var path: String?
    
    @Flag(name: .long, help: "Create the file in the front-most Finder window.")
    var frontFinder: Bool = false
    
    @Option(name: .shortAndLong, help: "The template name to use.")
    var template: String?
    
    @Flag(name: .shortAndLong, help: "Open the file immediately after creation (overrides settings).")
    var open: Bool = false
    
    @Option(name: .long, help: "Extension of the file (e.g., md, txt) (overrides settings).")
    var ext: String?
    
    private func getCurrentFinderPath() -> String? {
        let script = """
        tell application "Finder"
            if (count of Finder windows) > 0 then
                try
                    set currentDir to target of front window as alias
                    return POSIX path of currentDir
                end try
            end if
            return POSIX path of (desktop as alias)
        end tell
        """
        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            let result = appleScript.executeAndReturnError(&error)
            return result.stringValue
        }
        return nil
    }
    
    private func postNotification(title: String, subtitle: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        let script = "display notification \"\(subtitle)\" with title \"\(title)\""
        process.arguments = ["-e", script]
        try? process.run()
    }
    
    mutating func run() throws {
        let settingsManager = SettingsManager.shared
        let settings = settingsManager.settings
        
        let finalExt = ext ?? settings.defaultExtension.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        let finalOpen = open || settings.openAfterCreation
        
        var targetDirPath: String
        let fileManager = FileManager.default
        
        if frontFinder {
            if let finderPath = getCurrentFinderPath() {
                targetDirPath = finderPath
            } else {
                targetDirPath = fileManager.currentDirectoryPath
                print("Could not get Finder path, fallback to current directory.")
            }
        } else {
            targetDirPath = path ?? fileManager.currentDirectoryPath
        }
        
        var targetDirURL = URL(fileURLWithPath: targetDirPath)
        targetDirURL = targetDirURL.resolvingSymlinksInPath()
        
        var isDir: ObjCBool = false
        if !fileManager.fileExists(atPath: targetDirURL.path, isDirectory: &isDir) || !isDir.boolValue {
            let err = "Error: Target path does not exist or is not a directory."
            print(err)
            postNotification(title: "ファイル作成エラー", subtitle: "対象フォルダが存在しません")
            throw ExitCode.failure
        }
        
        let namingRule = settings.namingRule
        var baseFilename = ""
        
        if namingRule.contains("タイムスタンプ") {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyyMMdd_HHmmss"
            baseFilename = "note-\(formatter.string(from: Date()))"
        } else {
            baseFilename = "new"
        }
        
        var targetURL = targetDirURL.appendingPathComponent("\(baseFilename).\(finalExt)")
        
        // Handle Collisions
        if fileManager.fileExists(atPath: targetURL.path) {
            switch settings.collisionStrategy {
            case .skip:
                print("File already exists. Skipping.")
                postNotification(title: "作成スキップ", subtitle: "同名ファイルが存在するためスキップしました")
                return
            case .overwrite:
                print("File already exists. Overwriting.")
                // proceed
            case .autoIncrement:
                var counter = 1
                while fileManager.fileExists(atPath: targetURL.path) {
                    targetURL = targetDirURL.appendingPathComponent("\(baseFilename)-\(counter).\(finalExt)")
                    counter += 1
                }
            }
        }
        
        var content = ""
        let templateTargetName = template ?? settings.templates.first?.name ?? ""
        if let matchedTemplate = settings.templates.first(where: { $0.name.lowercased().contains(templateTargetName.lowercased()) }) {
            content = matchedTemplate.content
        }
        
        content = content.replacingOccurrences(of: "{{fileName}}", with: targetURL.deletingPathExtension().lastPathComponent)
        content = content.replacingOccurrences(of: "{{date}}", with: ISO8601DateFormatter().string(from: Date()))
        
        // Handle Line endings
        let targetLineEnding = settings.lineEnding.string
        content = content.replacingOccurrences(of: "\r\n", with: "\n") // normalize
        if targetLineEnding == "\r\n" {
            content = content.replacingOccurrences(of: "\n", with: "\r\n")
        }
        
        // Handle Encoding
        guard let dataToWrite = content.data(using: settings.encoding.stringEncoding) else {
            let err = "Error mapping string to target encoding."
            print(err)
            postNotification(title: "エンコーディングエラー", subtitle: err)
            throw ExitCode.failure
        }
        
        do {
            try dataToWrite.write(to: targetURL, options: .atomic)
            print("Successfully created: \(targetURL.path)")
            
            if finalOpen {
                if settings.specificEditorURL.isEmpty {
                    NSWorkspace.shared.open(targetURL)
                } else {
                    let editorURL = URL(fileURLWithPath: settings.specificEditorURL)
                    NSWorkspace.shared.open([targetURL], withApplicationAt: editorURL, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
                }
            }
        } catch {
            let err = "Error writing failure: \(error.localizedDescription)"
            print(err)
            postNotification(title: "ファイル作成エラー", subtitle: error.localizedDescription)
            throw ExitCode.failure
        }
    }
}
