import AVFoundation
import AppKit
import DiktatCore
import SwiftUI

struct SettingsView: View {
    let dictation: Dictation
    @AppStorage("micUID") private var micUID = ""
    @AppStorage("saveHistory") private var saveHistory = true
    @State private var mics: [AVCaptureDevice] = []
    @State private var confirmDeleteAll = false
    @State private var error: String?

    var body: some View {
        Form {
            Picker("Mikrofon", selection: $micUID) {
                Text("Systémový").tag("")
                ForEach(mics, id: \.uniqueID) { Text($0.localizedName).tag($0.uniqueID) }
            }
            Toggle("Ukládat historii", isOn: $saveHistory)
            Button("Smazat celou historii…", role: .destructive) { confirmDeleteAll = true }
            LabeledContent("Data") {
                HStack {
                    Text(Paths.root.path).textSelection(.enabled).lineLimit(1).truncationMode(.middle)
                    Button("Otevřít ve Finderu") {
                        try? FileManager.default.createDirectory(at: Paths.root, withIntermediateDirectories: true)
                        NSWorkspace.shared.open(Paths.root)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            mics = AVCaptureDevice.DiscoverySession(
                deviceTypes: [.microphone, .external], mediaType: .audio, position: .unspecified).devices
        }
        .confirmationDialog("Smazat celou historii?", isPresented: $confirmDeleteAll) {
            Button("Smazat vše", role: .destructive) {
                do {
                    try HistoryStore(directory: Paths.history).deleteAll()
                } catch {
                    self.error = error.localizedDescription
                }
                dictation.historyDidChange()
            }
        } message: {
            Text("Všechny přepisy i nahrávky se nenávratně smažou.")
        }
        .alert("Chyba", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
        } message: {
            Text(error ?? "")
        }
    }
}
