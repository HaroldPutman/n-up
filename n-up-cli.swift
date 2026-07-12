import Foundation
import PDFKit

@main
struct NUpCLI {
    static func main() throws {
        let args = CommandLine.arguments
        guard args.count >= 3 else {
            fputs("Usage: n-up-cli <input.pdf> <output.pdf>\n", stderr)
            exit(1)
        }

        let inputURL = URL(fileURLWithPath: args[1])
        let outputURL = URL(fileURLWithPath: args[2])

        guard let source = PDFDocument(url: inputURL) else {
            throw NUpError.unreadableSource
        }

        let processor = NUpProcessor()
        let layout = try processor.layout(for: source)
        let output = try processor.makeNUpPDF(from: source)

        if FileManager.default.fileExists(atPath: outputURL.path) {
            try FileManager.default.removeItem(at: outputURL)
        }

        guard output.write(to: outputURL) else {
            throw NUpError.couldNotCreateOutput
        }

        print(String(format: "Source pages: %d", source.pageCount))
        print(String(format: "Source page size: %.2f\" x %.2f\"", layout.sourcePageWidth / 72, layout.sourcePageHeight / 72))
        print("Layout: \(layout.columns) x \(layout.rows) = \(layout.pagesPerSheet) per sheet")
        print("Output pages: \(output.pageCount)")
        print("Wrote \(outputURL.path)")
    }
}
