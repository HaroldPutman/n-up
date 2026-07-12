import AppKit
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class NUpViewModel: ObservableObject {
    @Published var sourceURL: URL?
    @Published var sourceDocument: PDFDocument?
    @Published var layout: NUpLayout?
    @Published var includeCutGaps = false {
        didSet {
            refreshLayout()
        }
    }
    @Published var statusMessage = "Drop a PDF here or choose a file to get started."
    @Published var isProcessing = false
    @Published var errorMessage: String?

    private let processor = NUpProcessor()

    var sourcePageCount: Int {
        sourceDocument?.pageCount ?? 0
    }

    var outputPageCount: Int {
        guard let layout, sourcePageCount > 0 else { return 0 }
        return Int(ceil(Double(sourcePageCount) / Double(layout.pagesPerSheet)))
    }

    func loadSource(from url: URL) {
        errorMessage = nil
        sourceURL = url

        guard let document = PDFDocument(url: url) else {
            resetSource()
            errorMessage = NUpError.unreadableSource.localizedDescription
            statusMessage = "Could not open the selected PDF."
            return
        }

        guard document.pageCount > 0 else {
            resetSource()
            errorMessage = NUpError.emptySource.localizedDescription
            statusMessage = "The PDF does not contain any pages."
            return
        }

        sourceDocument = document
        refreshLayout()
    }

    func refreshLayout() {
        guard let sourceDocument else {
            layout = nil
            return
        }

        do {
            layout = try processor.layout(for: sourceDocument, includeCutGaps: includeCutGaps)
            errorMessage = nil
            statusMessage = "Ready to create an n-up PDF."
        } catch {
            layout = nil
            errorMessage = error.localizedDescription
            statusMessage = "This PDF cannot be arranged on letter-size paper."
        }
    }

    func createNUpPDF() async -> URL? {
        guard let sourceDocument, let sourceURL else { return nil }

        isProcessing = true
        errorMessage = nil
        defer { isProcessing = false }

        do {
            let outputDocument = try processor.makeNUpPDF(
                from: sourceDocument,
                includeCutGaps: includeCutGaps
            )
            let baseName = sourceURL.deletingPathExtension().lastPathComponent
            let outputURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(baseName) n-up.pdf")

            if FileManager.default.fileExists(atPath: outputURL.path) {
                try FileManager.default.removeItem(at: outputURL)
            }

            guard outputDocument.write(to: outputURL) else {
                throw NUpError.couldNotCreateOutput
            }

            statusMessage = "Created \(outputDocument.pageCount) sheet\(outputDocument.pageCount == 1 ? "" : "s")."
            return outputURL
        } catch {
            errorMessage = error.localizedDescription
            statusMessage = "Failed to create the n-up PDF."
            return nil
        }
    }

    private func resetSource(keepingURL: Bool = false) {
        sourceDocument = nil
        layout = nil
        if !keepingURL {
            sourceURL = nil
        }
    }
}

struct ContentView: View {
    @StateObject private var viewModel = NUpViewModel()
    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            dropZone

            if viewModel.sourceDocument != nil {
                Toggle("Add 2 pt cut gaps between pages", isOn: $viewModel.includeCutGaps)
                    .toggleStyle(.checkbox)
            }

            if let layout = viewModel.layout, viewModel.sourcePageCount > 0 {
                summaryCard(layout: layout)
            }

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text(viewModel.statusMessage)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                Button("Choose PDF…") {
                    choosePDF()
                }

                Spacer()

                Button("Create n-up PDF") {
                    Task { await createAndSave() }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(viewModel.layout == nil || viewModel.isProcessing)
            }
        }
        .padding(24)
        .frame(minWidth: 480, minHeight: 420)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("n-up")
                .font(.largeTitle.bold())

            Text("Arrange small PDF pages onto 8.5\" × 11\" sheets with 0.25\" margins.")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }

    private var dropZone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    isTargeted ? Color.accentColor : Color.secondary.opacity(0.35),
                    style: StrokeStyle(lineWidth: 2, dash: [8])
                )
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isTargeted ? Color.accentColor.opacity(0.08) : Color(nsColor: .controlBackgroundColor))
                )

            VStack(spacing: 10) {
                Image(systemName: "doc.richtext")
                    .font(.system(size: 34))
                    .foregroundStyle(.secondary)

                if let sourceURL = viewModel.sourceURL {
                    Text(sourceURL.lastPathComponent)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                } else {
                    Text("Drop PDF Here")
                        .font(.headline)
                }

                Text("Letter output • 0.25\" minimum margins")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .frame(height: 180)
        .onDrop(of: [UTType.pdf], isTargeted: $isTargeted) { providers in
            handleDrop(providers)
        }
    }

    private func summaryCard(layout: NUpLayout) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Layout")
                .font(.headline)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                GridRow {
                    Text("Source page size")
                    Text(pageSizeDescription(width: layout.sourcePageWidth, height: layout.sourcePageHeight))
                }
                GridRow {
                    Text("Pages per sheet")
                    Text("\(layout.columns) × \(layout.rows) = \(layout.pagesPerSheet)")
                }
                GridRow {
                    Text("Source pages")
                    Text("\(viewModel.sourcePageCount)")
                }
                GridRow {
                    Text("Output sheets")
                    Text("\(viewModel.outputPageCount)")
                }
            }
            .font(.callout)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }

    private func pageSizeDescription(width: CGFloat, height: CGFloat) -> String {
        String(format: "%.2f\" × %.2f\"", width / 72, height / 72)
    }

    private func choosePDF() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        viewModel.loadSource(from: url)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.pdf.identifier) }) else {
            return false
        }

        provider.loadItem(forTypeIdentifier: UTType.pdf.identifier, options: nil) { item, _ in
            let url: URL?
            if let droppedURL = item as? URL {
                url = droppedURL
            } else if let data = item as? Data {
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent("dropped-\(UUID().uuidString).pdf")
                try? data.write(to: tempURL)
                url = tempURL
            } else {
                url = nil
            }

            guard let url else { return }

            Task { @MainActor in
                viewModel.loadSource(from: url)
            }
        }

        return true
    }

    private func createAndSave() async {
        guard let outputURL = await viewModel.createNUpPDF() else { return }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = outputURL.lastPathComponent
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let destination = panel.url else { return }

        do {
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: outputURL, to: destination)
            viewModel.statusMessage = "Saved to \(destination.lastPathComponent)."
        } catch {
            viewModel.errorMessage = error.localizedDescription
            viewModel.statusMessage = "Could not save the output PDF."
        }
    }
}
