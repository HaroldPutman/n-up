import Foundation
import PDFKit

enum NUpError: LocalizedError {
    case unreadableSource
    case emptySource
    case incompatiblePageSize
    case couldNotCreateOutput

    var errorDescription: String? {
        switch self {
        case .unreadableSource:
            return "The selected file could not be opened as a PDF."
        case .emptySource:
            return "The PDF does not contain any pages."
        case .incompatiblePageSize:
            return "The page size is too large to fit on a letter-size sheet with the required margins."
        case .couldNotCreateOutput:
            return "The n-up PDF could not be created."
        }
    }
}

struct NUpProcessor {
    let minimumMargin: CGFloat
    let outputPageWidth: CGFloat
    let outputPageHeight: CGFloat

    init(
        minimumMarginInches: CGFloat = 0.25,
        outputPageWidthInches: CGFloat = 8.5,
        outputPageHeightInches: CGFloat = 11
    ) {
        minimumMargin = minimumMarginInches * 72
        outputPageWidth = outputPageWidthInches * 72
        outputPageHeight = outputPageHeightInches * 72
    }

    func layout(for source: PDFDocument, includeCutGaps: Bool = false) throws -> NUpLayout {
        guard let firstPage = source.page(at: 0) else {
            throw NUpError.emptySource
        }

        let bounds = firstPage.bounds(for: .mediaBox)
        let pageGap = includeCutGaps ? NUpLayout.defaultPageGap : 0
        guard let layout = NUpLayout.compute(
            sourcePageWidth: bounds.width,
            sourcePageHeight: bounds.height,
            outputPageWidth: outputPageWidth,
            outputPageHeight: outputPageHeight,
            minimumMargin: minimumMargin,
            pageGap: pageGap
        ) else {
            throw NUpError.incompatiblePageSize
        }

        return layout
    }

    func makeNUpPDF(from source: PDFDocument, includeCutGaps: Bool = false) throws -> PDFDocument {
        let layout = try layout(for: source, includeCutGaps: includeCutGaps)
        let output = PDFDocument()

        var sourceIndex = 0
        while sourceIndex < source.pageCount {
            let pageData = try renderSheet(
                from: source,
                startingAt: sourceIndex,
                layout: layout
            )

            guard let sheetDocument = PDFDocument(data: pageData),
                  let sheetPage = sheetDocument.page(at: 0) else {
                throw NUpError.couldNotCreateOutput
            }

            output.insert(sheetPage, at: output.pageCount)
            sourceIndex += layout.pagesPerSheet
        }

        return output
    }

    private func renderSheet(
        from source: PDFDocument,
        startingAt startIndex: Int,
        layout: NUpLayout
    ) throws -> Data {
        var mediaBox = CGRect(
            x: 0,
            y: 0,
            width: layout.outputPageWidth,
            height: layout.outputPageHeight
        )

        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw NUpError.couldNotCreateOutput
        }

        context.beginPDFPage(nil)

        for slot in 0..<layout.pagesPerSheet {
            let sourceIndex = startIndex + slot
            guard sourceIndex < source.pageCount,
                  let sourcePage = source.page(at: sourceIndex),
                  let pageRef = sourcePage.pageRef else {
                continue
            }

            let column = slot % layout.columns
            let row = slot / layout.columns
            let origin = layout.cellOrigin(column: column, row: row)

            context.saveGState()
            context.translateBy(x: origin.x, y: origin.y)
            context.drawPDFPage(pageRef)
            context.restoreGState()
        }

        context.endPDFPage()
        context.closePDF()

        return data as Data
    }
}
