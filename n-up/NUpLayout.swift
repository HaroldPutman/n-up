import CoreGraphics
import Foundation

struct NUpLayout: Equatable {
    static let defaultPageGap: CGFloat = 2

    let columns: Int
    let rows: Int
    let pagesPerSheet: Int
    let leftMargin: CGFloat
    let bottomMargin: CGFloat
    let pageGap: CGFloat
    let sourcePageWidth: CGFloat
    let sourcePageHeight: CGFloat
    let outputPageWidth: CGFloat
    let outputPageHeight: CGFloat

    var gridWidth: CGFloat {
        (CGFloat(columns) * sourcePageWidth) + (CGFloat(columns - 1) * pageGap)
    }

    var gridHeight: CGFloat {
        (CGFloat(rows) * sourcePageHeight) + (CGFloat(rows - 1) * pageGap)
    }

    static func compute(
        sourcePageWidth: CGFloat,
        sourcePageHeight: CGFloat,
        outputPageWidth: CGFloat = 8.5 * 72,
        outputPageHeight: CGFloat = 11 * 72,
        minimumMargin: CGFloat = 0.25 * 72,
        pageGap: CGFloat = defaultPageGap
    ) -> NUpLayout? {
        guard sourcePageWidth > 0, sourcePageHeight > 0 else { return nil }

        let availableWidth = outputPageWidth - (2 * minimumMargin)
        let availableHeight = outputPageHeight - (2 * minimumMargin)
        guard availableWidth > 0, availableHeight > 0 else { return nil }

        let columns = Int(floor(availableWidth / sourcePageWidth))
        let rows = Int(floor(availableHeight / sourcePageHeight))
        guard columns > 0, rows > 0 else { return nil }

        let gridWidth = (CGFloat(columns) * sourcePageWidth) + (CGFloat(columns - 1) * pageGap)
        let gridHeight = (CGFloat(rows) * sourcePageHeight) + (CGFloat(rows - 1) * pageGap)

        return NUpLayout(
            columns: columns,
            rows: rows,
            pagesPerSheet: columns * rows,
            leftMargin: (outputPageWidth - gridWidth) / 2,
            bottomMargin: (outputPageHeight - gridHeight) / 2,
            pageGap: pageGap,
            sourcePageWidth: sourcePageWidth,
            sourcePageHeight: sourcePageHeight,
            outputPageWidth: outputPageWidth,
            outputPageHeight: outputPageHeight
        )
    }

    func cellOrigin(column: Int, row: Int) -> CGPoint {
        let x = leftMargin + (CGFloat(column) * (sourcePageWidth + pageGap))
        let bottomRow = rows - 1 - row
        let y = bottomMargin + (CGFloat(bottomRow) * (sourcePageHeight + pageGap))
        return CGPoint(x: x, y: y)
    }
}
