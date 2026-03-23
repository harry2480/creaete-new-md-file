import SwiftUI
import AppKit
import CreateNewMDBase

@main
struct CreateNewMDApp: App {
    @StateObject private var settingsManager = SettingsManager.shared
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup("設定 - CreateNewMD") {
            SettingsView()
                .environmentObject(settingsManager)
                .frame(minWidth: 500, minHeight: 400)
                .onAppear {
                    appDelegate.settingsManager = settingsManager
                }
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var settingsManager: SettingsManager? {
        didSet {
            updateMenuBarVisibility()
        }
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Init happens here
        NotificationCenter.default.addObserver(self, selector: #selector(updateMenuBarVisibility), name: UserDefaults.didChangeNotification, object: nil)
        
        DispatchQueue.main.async {
            self.updateMenuBarVisibility()
        }
    }
    
    @objc func updateMenuBarVisibility() {
        let show = settingsManager?.settings.showInMenuBar ?? true
        if show {
            if statusItem == nil {
                statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                if let button = statusItem?.button {
                    button.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: "CreateNewMD")
                }
                
                let menu = NSMenu()
                
                let createItem = NSMenuItem(title: "新規ファイルを作成 (最前面)", action: #selector(createFile), keyEquivalent: "M")
                createItem.keyEquivalentModifierMask = [.command, .shift]
                createItem.target = self
                menu.addItem(createItem)
                
                menu.addItem(NSMenuItem.separator())
                
                let settingsItem = NSMenuItem(title: "設定を開く...", action: #selector(openSettings), keyEquivalent: ",")
                settingsItem.target = self
                menu.addItem(settingsItem)
                
                let quitItem = NSMenuItem(title: "終了", action: #selector(quitApp), keyEquivalent: "q")
                quitItem.target = self
                menu.addItem(quitItem)
                
                statusItem?.menu = menu
            }
        } else {
            if let item = statusItem {
                NSStatusBar.system.removeStatusItem(item)
                statusItem = nil
            }
        }
    }
    
    @objc func createFile() {
        let cliPath = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("create-md").path
        let process = Process()
        process.executableURL = URL(fileURLWithPath: cliPath)
        process.arguments = ["--front-finder"]
        try? process.run()
    }
    
    @objc func openSettings() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        if let window = NSApplication.shared.windows.first {
            window.makeKeyAndOrderFront(nil)
        }
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

struct SettingsView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    
    var body: some View {
        TabView {
            GeneralSettingsView()
            .tabItem {
                Label("一般", systemImage: "gear")
            }
            
            TemplateManageView()
            .tabItem {
                Label("テンプレート", systemImage: "doc.text.fill")
            }
            
            AdvancedSettingsView()
            .tabItem {
                Label("詳細", systemImage: "slider.horizontal.3")
            }
        }
        .padding()
    }
}

struct GeneralSettingsView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    
    var body: some View {
        Form {
            Section(header: Text("作成設定").font(.headline)) {
                Picker("デフォルト拡張子:", selection: $settingsManager.settings.defaultExtension) {
                    Text(".md").tag(".md")
                    Text(".txt").tag(".txt")
                    Text("カスタム").tag("custom")
                }
                .pickerStyle(.radioGroup)
                
                Picker("命名ルール:", selection: $settingsManager.settings.namingRule) {
                    Text("タイムスタンプ (note-YYYYMMDD_HHMM)").tag("タイムスタンプ (note-YYYYMMDD_HHMM)")
                    Text("指定プレフィックス＋連番 (new-1)").tag("指定プレフィックス＋連番 (new-1)")
                }
                
                Toggle("作成後に指定したエディタで自動的に開く", isOn: $settingsManager.settings.openAfterCreation)
                
                if settingsManager.settings.openAfterCreation {
                    HStack {
                        Text("開くアプリ:")
                        TextField("パス (空ならデフォルト)", text: $settingsManager.settings.specificEditorURL)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        Button("選択") {
                            let openPanel = NSOpenPanel()
                            openPanel.canChooseFiles = true
                            openPanel.canChooseDirectories = false
                            openPanel.allowedContentTypes = [.application]
                            if openPanel.runModal() == .OK, let url = openPanel.url {
                                settingsManager.settings.specificEditorURL = url.path
                            }
                        }
                    }
                    .padding(.leading, 20)
                }
            }
            .padding(.bottom, 10)
            
            Section(header: Text("インテグレーション").font(.headline)) {
                Toggle("メニューバーにアイコンを表示", isOn: $settingsManager.settings.showInMenuBar)
                Text("チェックを入れると右上のメニューバーから操作できます。")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.bottom, 10)
            
            Section {
                Button("設定を保存して閉じる") {
                    settingsManager.save()
                    NSApplication.shared.keyWindow?.close()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }
}

struct AdvancedSettingsView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    
    var body: some View {
        Form {
            Section(header: Text("エンコーディングと改行コード").font(.headline)) {
                Picker("エンコーディング:", selection: $settingsManager.settings.encoding) {
                    Text("UTF-8").tag(FileEncoding.utf8)
                    Text("Shift-JIS").tag(FileEncoding.shiftJIS)
                    Text("UTF-16").tag(FileEncoding.utf16)
                }
                
                Picker("改行コード:", selection: $settingsManager.settings.lineEnding) {
                    Text("LF (macOS/Unix)").tag(LineEnding.lf)
                    Text("CRLF (Windows)").tag(LineEnding.crlf)
                }
            }
            .padding(.bottom, 10)
            
            Section(header: Text("ファイル名が衝突した時の挙動").font(.headline)) {
                Picker("衝突時のアクション:", selection: $settingsManager.settings.collisionStrategy) {
                    Text("連番を付与 (new, new-1)").tag(CollisionStrategy.autoIncrement)
                    Text("スキップ (作成しない)").tag(CollisionStrategy.skip)
                    Text("上書きする").tag(CollisionStrategy.overwrite)
                }
                .pickerStyle(.radioGroup)
            }
            
            Spacer()
            
            Section {
                Button("設定を保存して閉じる") {
                    settingsManager.save()
                    NSApplication.shared.keyWindow?.close()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }
}

struct TemplateManageView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    @State private var selectedTemplateId: UUID?
    
    var selectedTemplateIndex: Int? {
        settingsManager.settings.templates.firstIndex(where: { $0.id == selectedTemplateId })
    }
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("テンプレートの管理")
                .font(.headline)
            Text("Finderからの作成時に利用する初期テキストを設定します。{{fileName}} や {{date}} などのタグが使えます。")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.bottom, 5)
            
            HStack {
                List(selection: $selectedTemplateId) {
                    ForEach(settingsManager.settings.templates) { template in
                        Text(template.name).tag(template.id)
                    }
                }
                .frame(width: 200)
                
                VStack(alignment: .leading) {
                    if let ix = selectedTemplateIndex {
                        VStack(alignment: .leading) {
                            Text("テンプレート名")
                            TextField("Name", text: $settingsManager.settings.templates[ix].name)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                            
                            Text("内容")
                                .padding(.top, 10)
                            TextEditor(text: $settingsManager.settings.templates[ix].content)
                                .font(.system(.body, design: .monospaced))
                                .border(Color.gray.opacity(0.3))
                            
                            HStack {
                                Spacer()
                                Button("変更を保存") {
                                    settingsManager.save()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    } else {
                        Text("テンプレートを選択してください")
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.leading, 10)
            }
            
            HStack {
                Button(action: {
                    let newTemplate = Template(name: "新規テンプレート", content: "")
                    settingsManager.settings.templates.append(newTemplate)
                    selectedTemplateId = newTemplate.id
                    settingsManager.save()
                }) {
                    Image(systemName: "plus")
                }
                Button(action: {
                    if let ix = selectedTemplateIndex {
                        settingsManager.settings.templates.remove(at: ix)
                        selectedTemplateId = nil
                        settingsManager.save()
                    }
                }) {
                    Image(systemName: "minus")
                }.disabled(selectedTemplateId == nil)
            }
            .padding(.top, 5)
        }
        .padding()
    }
}
