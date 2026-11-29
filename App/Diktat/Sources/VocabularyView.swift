import DiktatCore
import SwiftUI

struct VocabularyView: View {
    private struct Row: Identifiable {
        let id = UUID()
        var from: String
        var to: String
    }

    @State private var rows: [Row] = []
    @State private var selection: Row.ID?
    @State private var error: String?
    // False until a load succeeds; guards save() so an unread file is never overwritten.
    @State private var loaded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Table(rows, selection: $selection) {
                TableColumn("Model napíše") { row in
                    TextField("Model napíše", text: binding(row.id, \.from)).labelsHidden()
                }
                TableColumn("Chci") { row in
                    TextField("Chci", text: binding(row.id, \.to)).labelsHidden()
                }
            }
            .disabled(!loaded)
            if !loaded {
                HStack {
                    Text("Slovník se nepodařilo načíst, úpravy jsou vypnuté.").foregroundStyle(.red)
                    Button("Zkusit znovu", action: load)
                }
            }
            Text("Každý tvar zvlášť (Stratil, Stratilovi…). Shoda na celé slovo, bez ohledu na velikost písmen.")
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("Přidat") {
                    let row = Row(from: "", to: "")
                    rows.append(row)
                    selection = row.id
                    save()
                }
                Button("Odebrat") {
                    rows.removeAll { $0.id == selection }
                    selection = nil
                    save()
                }
                .disabled(selection == nil)
            }
            .disabled(!loaded)
        }
        .padding()
        .frame(minWidth: 460, minHeight: 320)
        .onAppear(perform: load)
        .alert("Chyba", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
        } message: {
            Text(error ?? "")
        }
    }

    private func load() {
        do {
            let read = try readJSONReportingBackup([VocabularyEntry].self, from: Paths.vocabulary, default: [])
            rows = read.value.map { Row(from: $0.from, to: $0.to) }
            loaded = true
            if let backup = read.backup { self.error = "Soubor byl poškozený, záloha: \(backup.lastPathComponent)" }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func binding(_ id: Row.ID, _ keyPath: WritableKeyPath<Row, String>) -> Binding<String> {
        Binding(
            get: { rows.first { $0.id == id }?[keyPath: keyPath] ?? "" },
            set: { value in
                guard let i = rows.firstIndex(where: { $0.id == id }) else { return }
                rows[i][keyPath: keyPath] = value
                save()
            })
    }

    // Empty rows are saved too; applyVocabulary ignores them at use time.
    private func save() {
        guard loaded else { return }
        do { try writeJSON(rows.map { VocabularyEntry(from: $0.from, to: $0.to) }, to: Paths.vocabulary) } catch {
            self.error = error.localizedDescription
        }
    }
}
