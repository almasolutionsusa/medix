import UIKit

struct ECGPDFGenerator {

    static let pageWidth: CGFloat = 792
    static let pageHeight: CGFloat = 612
    static let margin: CGFloat = 14.175  // 0.5 cm ≈ 5mm

    static let leadNames = ["I", "II", "III", "aVR", "aVL", "aVF",
                            "V1", "V2", "V3", "V4", "V5", "V6"]

    enum PDFLeadLayout: String {
        case twelveByOne = "12x1"
        case sixByTwo = "6x2"
        case threeByFour = "3x4"
    }

    struct RecordingInfo {
        let patientFirstName: String
        let patientLastName: String
        let patientMRN: String
        let dateOfBirth: Date
        let recordingDate: Date
        let durationSeconds: Int?
        let samplingRate: Int
        let heartRate: Int
        let leadLayout: PDFLeadLayout
        let facilityName: String
        let lowPassFilter: Int   // 0=Off, 40, 70, 100
        let acNotchFilter: Int   // 0=Off, 50, 60
        let emgFilter: Int       // 0=Off, 1=Weak, 2=Strong
    }

    // Standard ECG paper speed: 25 mm/sec → 5 small boxes (1mm each) = 1 second
    static let paperSpeedMmPerSec: CGFloat = 25.0

    /// Generates a PDF from buffered ECG data and saves it to Documents.
    /// The time axis is synced to the grid: 5 small squares = 1 second at 25mm/s.
    /// Long recordings automatically span multiple pages.
    /// Returns the relative file path within Documents, or nil on failure.
    static func generatePDF(
        ecgData: [[NSNumber]],
        info: RecordingInfo,
        analysisResult: ECGAnalysisResult? = nil
    ) -> String? {
        guard ecgData.count == 12 else { return nil }
        let sampleCount = ecgData[0].count
        guard sampleCount > 0, info.samplingRate > 0 else { return nil }

        let fileName = "ECG_\(info.patientMRN)_\(filenameDateString(info.recordingDate)).pdf"
        let relativePath = "ECGRecordings/\(fileName)"

        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let directoryURL = documentsURL.appendingPathComponent("ECGRecordings")
        try? FileManager.default.createDirectory(at: directoryURL,
                                                  withIntermediateDirectories: true)

        let fileURL = documentsURL.appendingPathComponent(relativePath)
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)

        UIGraphicsBeginPDFContextToFile(fileURL.path, pageRect, pdfMetadata(info: info))

        // Total time in seconds
        let totalSeconds = CGFloat(sampleCount) / CGFloat(info.samplingRate)
        // Fixed: 10 seconds per page
        let secondsPerPage: CGFloat = 10.0
        let tracePages = max(1, Int(ceil(totalSeconds / secondsPerPage)))
        let hasAnalysisPage = analysisResult?.succeeded == true
        let totalPages = tracePages + (hasAnalysisPage ? 1 : 0)

        let samplesPerPage = Int(secondsPerPage * CGFloat(info.samplingRate))

        for page in 0..<tracePages {
            UIGraphicsBeginPDFPage()

            guard let context = UIGraphicsGetCurrentContext() else { continue }

            let headerBottom = drawHeader(info: info, in: pageRect, page: page + 1, totalPages: totalPages)

            let sampleStart = page * samplesPerPage
            let sampleEnd = min(sampleStart + samplesPerPage, sampleCount)

            let pageEcgData = ecgData.map { lead in
                Array(lead[sampleStart..<sampleEnd])
            }

            switch info.leadLayout {
            case .threeByFour:
                drawECGTraces3x4(ecgData: pageEcgData,
                                 info: info,
                                 in: pageRect,
                                 topOffset: headerBottom,
                                 context: context)
            case .sixByTwo:
                drawECGTraces6x2(ecgData: pageEcgData,
                                 info: info,
                                 in: pageRect,
                                 topOffset: headerBottom,
                                 context: context)
            case .twelveByOne:
                let pageSeconds = CGFloat(sampleEnd - sampleStart) / CGFloat(info.samplingRate)
                drawECGTraces(ecgData: pageEcgData,
                              info: info,
                              in: pageRect,
                              topOffset: headerBottom,
                              context: context,
                              pageSeconds: pageSeconds)
            }

            // Footer
            drawFooter(info: info, in: pageRect, context: context)
        }

        // Analysis summary page (after all trace pages)
        if let analysis = analysisResult, analysis.succeeded {
            UIGraphicsBeginPDFPage()
            if let context = UIGraphicsGetCurrentContext() {
                drawAnalysisSummaryPage(
                    analysis: analysis,
                    info: info,
                    in: pageRect,
                    page: totalPages,
                    totalPages: totalPages,
                    context: context
                )
            }
        }

        UIGraphicsEndPDFContext()
        return relativePath
    }

    /// Resolves a relative pdfFilePath to an absolute file URL.
    static func pdfFileURL(relativePath: String) -> URL {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documentsURL.appendingPathComponent(relativePath)
    }

    // MARK: - Header

    private static func drawHeader(info: RecordingInfo, in pageRect: CGRect, page: Int = 1, totalPages: Int = 1) -> CGFloat {
        var y = margin

        let bodyFont = UIFont.systemFont(ofSize: 9)
        let bodyAttrs: [NSAttributedString.Key: Any] = [.font: bodyFont]
        let grayAttrs: [NSAttributedString.Key: Any] = [.font: bodyFont, .foregroundColor: UIColor.gray]
        let redAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 9), .foregroundColor: UIColor.red]

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"

        let dobFormatter = DateFormatter()
        dobFormatter.dateFormat = "yyyy-MM-dd"

        let age = Calendar.current.dateComponents([.year], from: info.dateOfBirth, to: Date()).year ?? 0

        let durationText: String
        if let secs = info.durationSeconds {
            durationText = "\(secs)s"
        } else {
            durationText = "Manual"
        }

        let heartRateText = info.heartRate > 0 ? "\(info.heartRate) bpm" : "N/A"

        // Line 0 (optional): Facility name
        if !info.facilityName.isEmpty {
            let facilityAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 10),
                .foregroundColor: UIColor.black
            ]
            (info.facilityName as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: facilityAttrs)
            y += 12
        }

        // Line 1: Patient name, DOB, age on left — date/time on upper right
        let leftLine1 = "\(info.patientLastName), \(info.patientFirstName)  |  DOB: \(dobFormatter.string(from: info.dateOfBirth))  |  Age: \(age)"
        (leftLine1 as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttrs)

        let dateText = dateFormatter.string(from: info.recordingDate)
        let dateSize = (dateText as NSString).size(withAttributes: grayAttrs)
        (dateText as NSString).draw(at: CGPoint(x: pageRect.width - margin - dateSize.width, y: y), withAttributes: grayAttrs)

        y += 11

        // Line 2: MRN, duration, sample rate, heart rate on left — page number + "Unconfirmed" on right
        let leftLine2 = "MRN: \(info.patientMRN)  |  \(durationText)  |  \(info.samplingRate) Hz  |  HR: \(heartRateText)"
        (leftLine2 as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttrs)

        var rightX = pageRect.width - margin
        let unconfirmedText = "Unconfirmed"
        let unconfirmedSize = (unconfirmedText as NSString).size(withAttributes: redAttrs)
        rightX -= unconfirmedSize.width
        (unconfirmedText as NSString).draw(at: CGPoint(x: rightX, y: y), withAttributes: redAttrs)

        if totalPages > 1 {
            let pageLabel = "Page \(page)/\(totalPages)  "
            let pageSize = (pageLabel as NSString).size(withAttributes: grayAttrs)
            rightX -= pageSize.width
            (pageLabel as NSString).draw(at: CGPoint(x: rightX, y: y), withAttributes: grayAttrs)
        }

        y += 11

        let separator = UIBezierPath()
        separator.move(to: CGPoint(x: margin, y: y))
        separator.addLine(to: CGPoint(x: pageRect.width - margin, y: y))
        UIColor.gray.setStroke()
        separator.lineWidth = 0.3
        separator.stroke()
        y += 2

        return y
    }

    // MARK: - ECG Grid

    /// Pixels per mm at 72 dpi for standard ECG paper.
    /// Standard ECG: 1 large box = 5mm, 1 small box = 1mm.
    private static let pixPerMm: CGFloat = 72.0 / 25.4  // ~2.835 px/mm

    private static func drawGrid(
        in rect: CGRect,
        context: CGContext
    ) {
        let smallBox = pixPerMm * 1.0   // 1mm
        let largeBox = pixPerMm * 5.0   // 5mm

        // Small grid lines (1mm) — light pink
        context.setStrokeColor(UIColor(red: 1.0, green: 0.85, blue: 0.85, alpha: 1.0).cgColor)
        context.setLineWidth(0.2)

        var x = rect.minX
        while x <= rect.maxX {
            context.move(to: CGPoint(x: x, y: rect.minY))
            context.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += smallBox
        }
        var y = rect.minY
        while y <= rect.maxY {
            context.move(to: CGPoint(x: rect.minX, y: y))
            context.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += smallBox
        }
        context.strokePath()

        // Large grid lines (5mm) — darker pink
        context.setStrokeColor(UIColor(red: 0.94, green: 0.56, blue: 0.56, alpha: 1.0).cgColor)
        context.setLineWidth(0.5)

        x = rect.minX
        while x <= rect.maxX {
            context.move(to: CGPoint(x: x, y: rect.minY))
            context.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += largeBox
        }
        y = rect.minY
        while y <= rect.maxY {
            context.move(to: CGPoint(x: rect.minX, y: y))
            context.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += largeBox
        }
        context.strokePath()
    }

    // MARK: - ECG Traces

    // Width of the calibration pulse area (flat + up + hold + down + flat)
    private static let calibrationWidth: CGFloat = pixPerMm * 4.5  // ~4.5mm total

    private static func drawECGTraces(
        ecgData: [[NSNumber]],
        info: RecordingInfo,
        in pageRect: CGRect,
        topOffset: CGFloat,
        context: CGContext,
        pageSeconds: CGFloat
    ) {
        let drawableWidth = pageRect.width - 2 * margin
        let drawableHeight = pageRect.height - topOffset - margin
        let rowHeight = drawableHeight / CGFloat(ecgData.count)

        let labelFont = UIFont.boldSystemFont(ofSize: 7)
        let labelAttrs: [NSAttributedString.Key: Any] = [
            .font: labelFont,
            .foregroundColor: UIColor.black
        ]

        // Trace fills the full available page width after the calibration area
        let traceWidth = drawableWidth - calibrationWidth
        let clampedTraceWidth = max(traceWidth, 1.0)

        // Draw ECG grid across the full page width
        let gridRect = CGRect(
            x: margin,
            y: topOffset,
            width: drawableWidth,
            height: drawableHeight
        )
        drawGrid(in: gridRect, context: context)

        // Standard ECG gain: 10 mm/mV
        let gainPxPerMV = pixPerMm * 10.0

        let sampleCount = ecgData[0].count
        guard sampleCount > 0 else { return }
        let pointsPerSample = clampedTraceWidth / CGFloat(sampleCount)

        // Compute uniform Y-scale across all leads
        let halfRow = rowHeight * 0.45
        let standardScale = gainPxPerMV / 1000.0
        var globalMaxAbs: CGFloat = 0
        for lead in ecgData {
            for sample in lead {
                let v = abs(CGFloat(sample.doubleValue))
                if v > globalMaxAbs { globalMaxAbs = v }
            }
        }
        let yScale: CGFloat
        if globalMaxAbs > 0 && globalMaxAbs * standardScale <= halfRow {
            yScale = standardScale
        } else if globalMaxAbs > 0 {
            yScale = halfRow / globalMaxAbs
        } else {
            yScale = standardScale
        }

        for (index, leadData) in ecgData.enumerated() {
            let rowY = topOffset + CGFloat(index) * rowHeight
            let baselineY = rowY + rowHeight / 2

            drawCalibrationPulse(
                context: context,
                startX: margin,
                baselineY: baselineY,
                halfRow: halfRow,
                gainPxPerMV: gainPxPerMV
            )

            // Lead label — underneath the calibration pulse
            let label = leadNames[index]
            let labelY = baselineY + 1
            (label as NSString).draw(at: CGPoint(x: margin + pixPerMm * 0.5 + 1, y: labelY), withAttributes: labelAttrs)

            guard !leadData.isEmpty else { continue }

            let traceStartX = margin + calibrationWidth
            let values = leadData.map { CGFloat($0.doubleValue) }

            // Downsample if too many points for the pixel width
            let step = max(1, sampleCount / Int(clampedTraceWidth * 2))

            context.setStrokeColor(UIColor.black.cgColor)
            context.setLineWidth(0.8)
            context.setLineJoin(.round)

            context.move(to: CGPoint(
                x: traceStartX,
                y: baselineY - values[0] * yScale
            ))

            for i in stride(from: step, to: values.count, by: step) {
                let x = traceStartX + CGFloat(i) * pointsPerSample
                let y = baselineY - values[i] * yScale
                context.addLine(to: CGPoint(x: x, y: y))
            }
            context.strokePath()
        }
    }

    // MARK: - 3x4 Layout Drawing

    /// Standard 3x4 ECG layout:
    /// Row 0: I,   aVR, V1, V4   (each showing sequential time segments)
    /// Row 1: II,  aVL, V2, V5
    /// Row 2: III, aVF, V3, V6
    /// Bottom: Lead II rhythm strip (full width, entire duration)
    ///
    /// Time is continuous across columns: col 0 = 0–2.5s, col 1 = 2.5–5s, etc.
    private static let leadOrder3x4: [[Int]] = [
        [0, 3, 6, 9],   // I, aVR, V1, V4
        [1, 4, 7, 10],  // II, aVL, V2, V5
        [2, 5, 8, 11]   // III, aVF, V3, V6
    ]

    private static func drawECGTraces3x4(
        ecgData: [[NSNumber]],
        info: RecordingInfo,
        in pageRect: CGRect,
        topOffset: CGFloat,
        context: CGContext
    ) {
        let drawableWidth = pageRect.width - 2 * margin
        let drawableHeight = pageRect.height - topOffset - margin
        let numRows = 4  // 3 lead rows + 1 rhythm strip
        let rowHeight = drawableHeight / CGFloat(numRows)
        let numCols = 4

        let colWidth = (drawableWidth - calibrationWidth) / CGFloat(numCols)

        let labelFont = UIFont.boldSystemFont(ofSize: 7)
        let labelAttrs: [NSAttributedString.Key: Any] = [
            .font: labelFont,
            .foregroundColor: UIColor.black
        ]

        // Draw ECG grid across the full drawable area (3 lead rows + rhythm strip)
        let gridRect = CGRect(
            x: margin,
            y: topOffset,
            width: drawableWidth,
            height: drawableHeight
        )
        drawGrid(in: gridRect, context: context)

        let gainPxPerMV = pixPerMm * 10.0
        let sampleCount = ecgData[0].count
        guard sampleCount > 0 else { return }

        // Samples per column (divide total samples into 4 time segments)
        let samplesPerCol = sampleCount / numCols

        // Compute a single uniform Y-scale for the 3 lead rows.
        // Find the maximum absolute value across all 12 leads so every trace
        // uses the same gain and adjacent columns align at their boundaries.
        let halfRow = rowHeight * 0.45
        let standardScale = gainPxPerMV / 1000.0
        var globalMaxAbs: CGFloat = 0
        for lead in 0..<12 {
            for sample in ecgData[lead] {
                let v = abs(CGFloat(sample.doubleValue))
                if v > globalMaxAbs { globalMaxAbs = v }
            }
        }
        let yScale: CGFloat
        if globalMaxAbs > 0 && globalMaxAbs * standardScale <= halfRow {
            yScale = standardScale
        } else if globalMaxAbs > 0 {
            yScale = halfRow / globalMaxAbs
        } else {
            yScale = standardScale
        }

        // Draw the 3 lead rows
        for row in 0..<3 {
            let rowY = topOffset + CGFloat(row) * rowHeight
            let baselineY = rowY + rowHeight / 2

            for col in 0..<numCols {
                let leadIndex = leadOrder3x4[row][col]
                let leadData = ecgData[leadIndex]

                // Time segment for this column
                let segStart = col * samplesPerCol
                let segEnd = min(segStart + samplesPerCol, leadData.count)
                guard segEnd > segStart else { continue }

                let segmentData = Array(leadData[segStart..<segEnd])
                let segmentCount = segmentData.count

                let cellX = margin + calibrationWidth + CGFloat(col) * colWidth

                // Draw calibration pulse only in the first column
                if col == 0 {
                    drawCalibrationPulse(
                        context: context,
                        startX: margin,
                        baselineY: baselineY,
                        halfRow: halfRow,
                        gainPxPerMV: gainPxPerMV
                    )
                }

                // Lead label at the start of each cell
                let label = leadNames[leadIndex]
                let labelY = baselineY - halfRow - 1
                (label as NSString).draw(
                    at: CGPoint(x: cellX + 2, y: labelY),
                    withAttributes: labelAttrs
                )

                // Draw trace for this segment using the uniform yScale
                let values = segmentData.map { CGFloat($0.doubleValue) }

                let pointsPerSample = colWidth / CGFloat(segmentCount)
                let step = max(1, segmentCount / Int(colWidth * 2))

                context.setStrokeColor(UIColor.black.cgColor)
                context.setLineWidth(0.8)
                context.setLineJoin(.round)

                context.move(to: CGPoint(
                    x: cellX,
                    y: baselineY - values[0] * yScale
                ))

                for i in stride(from: step, to: values.count, by: step) {
                    let x = cellX + CGFloat(i) * pointsPerSample
                    let y = baselineY - values[i] * yScale
                    context.addLine(to: CGPoint(x: x, y: y))
                }
                context.strokePath()
            }
        }

        // Draw Lead II rhythm strip (row 3, full width)
        let rhythmRowY = topOffset + 3.0 * rowHeight
        let rhythmBaselineY = rhythmRowY + rowHeight / 2
        let rhythmHalfRow = rowHeight * 0.45

        // Calibration pulse for rhythm strip
        drawCalibrationPulse(
            context: context,
            startX: margin,
            baselineY: rhythmBaselineY,
            halfRow: rhythmHalfRow,
            gainPxPerMV: gainPxPerMV
        )

        // Rhythm strip label
        let rhythmLabel = "II"
        let rhythmLabelY = rhythmBaselineY - rhythmHalfRow - 1
        (rhythmLabel as NSString).draw(
            at: CGPoint(x: margin + calibrationWidth + 2, y: rhythmLabelY),
            withAttributes: labelAttrs
        )

        // Draw Lead II across full width using the same uniform yScale
        let leadIIData = ecgData[1]
        let traceWidth = drawableWidth - calibrationWidth
        let clampedTraceWidth = max(traceWidth, 1.0)
        let values = leadIIData.map { CGFloat($0.doubleValue) }

        let pointsPerSample = clampedTraceWidth / CGFloat(sampleCount)
        let step = max(1, sampleCount / Int(clampedTraceWidth * 2))
        let traceStartX = margin + calibrationWidth

        context.setStrokeColor(UIColor.black.cgColor)
        context.setLineWidth(0.8)
        context.setLineJoin(.round)

        context.move(to: CGPoint(
            x: traceStartX,
            y: rhythmBaselineY - values[0] * yScale
        ))

        for i in stride(from: step, to: values.count, by: step) {
            let x = traceStartX + CGFloat(i) * pointsPerSample
            let y = rhythmBaselineY - values[i] * yScale
            context.addLine(to: CGPoint(x: x, y: y))
        }
        context.strokePath()
    }

    // MARK: - 6x2 Layout Drawing

    /// Standard 6x2 ECG layout:
    /// Row 0: I   (1st half), V1 (2nd half)
    /// Row 1: II  (1st half), V2 (2nd half)
    /// Row 2: III (1st half), V3 (2nd half)
    /// Row 3: aVR (1st half), V4 (2nd half)
    /// Row 4: aVL (1st half), V5 (2nd half)
    /// Row 5: aVF (1st half), V6 (2nd half)
    /// Bottom: Lead II rhythm strip (full width, entire duration)
    ///
    /// Time is continuous across columns: col 0 = first half, col 1 = second half.
    private static let leadOrder6x2: [[Int]] = [
        [0, 6],   // I, V1
        [1, 7],   // II, V2
        [2, 8],   // III, V3
        [3, 9],   // aVR, V4
        [4, 10],  // aVL, V5
        [5, 11]   // aVF, V6
    ]

    private static func drawECGTraces6x2(
        ecgData: [[NSNumber]],
        info: RecordingInfo,
        in pageRect: CGRect,
        topOffset: CGFloat,
        context: CGContext
    ) {
        let drawableWidth = pageRect.width - 2 * margin
        let drawableHeight = pageRect.height - topOffset - margin
        let numRows = 7  // 6 lead rows + 1 rhythm strip
        let rowHeight = drawableHeight / CGFloat(numRows)
        let numCols = 2

        let colWidth = (drawableWidth - calibrationWidth) / CGFloat(numCols)

        let labelFont = UIFont.boldSystemFont(ofSize: 7)
        let labelAttrs: [NSAttributedString.Key: Any] = [
            .font: labelFont,
            .foregroundColor: UIColor.black
        ]

        // Draw ECG grid
        let gridRect = CGRect(
            x: margin,
            y: topOffset,
            width: drawableWidth,
            height: drawableHeight
        )
        drawGrid(in: gridRect, context: context)

        let gainPxPerMV = pixPerMm * 10.0
        let sampleCount = ecgData[0].count
        guard sampleCount > 0 else { return }

        // Samples per column (divide total samples into 2 time segments)
        let samplesPerCol = sampleCount / numCols

        // Compute uniform Y-scale across all 12 leads
        let halfRow = rowHeight * 0.45
        let standardScale = gainPxPerMV / 1000.0
        var globalMaxAbs: CGFloat = 0
        for lead in 0..<12 {
            for sample in ecgData[lead] {
                let v = abs(CGFloat(sample.doubleValue))
                if v > globalMaxAbs { globalMaxAbs = v }
            }
        }
        let yScale: CGFloat
        if globalMaxAbs > 0 && globalMaxAbs * standardScale <= halfRow {
            yScale = standardScale
        } else if globalMaxAbs > 0 {
            yScale = halfRow / globalMaxAbs
        } else {
            yScale = standardScale
        }

        // Draw the 6 lead rows
        for row in 0..<6 {
            let rowY = topOffset + CGFloat(row) * rowHeight
            let baselineY = rowY + rowHeight / 2

            for col in 0..<numCols {
                let leadIndex = leadOrder6x2[row][col]
                let leadData = ecgData[leadIndex]

                let segStart = col * samplesPerCol
                let segEnd = min(segStart + samplesPerCol, leadData.count)
                guard segEnd > segStart else { continue }

                let segmentData = Array(leadData[segStart..<segEnd])
                let segmentCount = segmentData.count

                let cellX = margin + calibrationWidth + CGFloat(col) * colWidth

                if col == 0 {
                    drawCalibrationPulse(
                        context: context,
                        startX: margin,
                        baselineY: baselineY,
                        halfRow: halfRow,
                        gainPxPerMV: gainPxPerMV
                    )
                }

                // Lead label
                let label = leadNames[leadIndex]
                let labelY = baselineY - halfRow - 1
                (label as NSString).draw(
                    at: CGPoint(x: cellX + 2, y: labelY),
                    withAttributes: labelAttrs
                )

                // Draw trace
                let values = segmentData.map { CGFloat($0.doubleValue) }

                let pointsPerSample = colWidth / CGFloat(segmentCount)
                let step = max(1, segmentCount / Int(colWidth * 2))

                context.setStrokeColor(UIColor.black.cgColor)
                context.setLineWidth(0.8)
                context.setLineJoin(.round)

                context.move(to: CGPoint(
                    x: cellX,
                    y: baselineY - values[0] * yScale
                ))

                for i in stride(from: step, to: values.count, by: step) {
                    let x = cellX + CGFloat(i) * pointsPerSample
                    let y = baselineY - values[i] * yScale
                    context.addLine(to: CGPoint(x: x, y: y))
                }
                context.strokePath()
            }
        }

        // Draw Lead II rhythm strip (row 6, full width)
        let rhythmRowY = topOffset + 6.0 * rowHeight
        let rhythmBaselineY = rhythmRowY + rowHeight / 2
        let rhythmHalfRow = rowHeight * 0.45

        drawCalibrationPulse(
            context: context,
            startX: margin,
            baselineY: rhythmBaselineY,
            halfRow: rhythmHalfRow,
            gainPxPerMV: gainPxPerMV
        )

        let rhythmLabel = "II"
        let rhythmLabelY = rhythmBaselineY - rhythmHalfRow - 1
        (rhythmLabel as NSString).draw(
            at: CGPoint(x: margin + calibrationWidth + 2, y: rhythmLabelY),
            withAttributes: labelAttrs
        )

        let leadIIData = ecgData[1]
        let traceWidth = drawableWidth - calibrationWidth
        let clampedTraceWidth = max(traceWidth, 1.0)
        let values = leadIIData.map { CGFloat($0.doubleValue) }

        let pointsPerSample = clampedTraceWidth / CGFloat(sampleCount)
        let step = max(1, sampleCount / Int(clampedTraceWidth * 2))
        let traceStartX = margin + calibrationWidth

        context.setStrokeColor(UIColor.black.cgColor)
        context.setLineWidth(0.8)
        context.setLineJoin(.round)

        context.move(to: CGPoint(
            x: traceStartX,
            y: rhythmBaselineY - values[0] * yScale
        ))

        for i in stride(from: step, to: values.count, by: step) {
            let x = traceStartX + CGFloat(i) * pointsPerSample
            let y = rhythmBaselineY - values[i] * yScale
            context.addLine(to: CGPoint(x: x, y: y))
        }
        context.strokePath()
    }

    // MARK: - Calibration Pulse

    private static func drawCalibrationPulse(
        context: CGContext,
        startX: CGFloat,
        baselineY: CGFloat,
        halfRow: CGFloat,
        gainPxPerMV: CGFloat
    ) {
        let calFlatBefore = pixPerMm * 0.5
        let calHold = pixPerMm * 2.5
        let calFlatAfter = pixPerMm * 1.0

        let calPulseHeight = gainPxPerMV
        let calYScale: CGFloat = calPulseHeight <= halfRow ? calPulseHeight : halfRow

        context.setStrokeColor(UIColor.black.cgColor)
        context.setLineWidth(0.6)
        context.setLineJoin(.miter)

        context.move(to: CGPoint(x: startX, y: baselineY))
        context.addLine(to: CGPoint(x: startX + calFlatBefore, y: baselineY))
        context.addLine(to: CGPoint(x: startX + calFlatBefore, y: baselineY - calYScale))
        context.addLine(to: CGPoint(x: startX + calFlatBefore + calHold, y: baselineY - calYScale))
        context.addLine(to: CGPoint(x: startX + calFlatBefore + calHold, y: baselineY))
        context.addLine(to: CGPoint(x: startX + calFlatBefore + calHold + calFlatAfter, y: baselineY))
        context.strokePath()
    }

    // MARK: - Analysis Summary Page

    private static func drawAnalysisSummaryPage(
        analysis: ECGAnalysisResult,
        info: RecordingInfo,
        in pageRect: CGRect,
        page: Int,
        totalPages: Int,
        context: CGContext
    ) {
        let headerBottom = drawHeader(info: info, in: pageRect, page: page, totalPages: totalPages)

        let sectionFont = UIFont.boldSystemFont(ofSize: 12)
        let sectionAttrs: [NSAttributedString.Key: Any] = [.font: sectionFont]
        let labelFont = UIFont.systemFont(ofSize: 9)
        let labelAttrs: [NSAttributedString.Key: Any] = [.font: labelFont, .foregroundColor: UIColor.darkGray]
        let valueFont = UIFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)
        let valueAttrs: [NSAttributedString.Key: Any] = [.font: valueFont]
        let subheadFont = UIFont.boldSystemFont(ofSize: 10)
        let subheadAttrs: [NSAttributedString.Key: Any] = [.font: subheadFont]

        var y = headerBottom + 6

        // Title
        ("ECG Analysis Summary" as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: sectionAttrs)
        y += 18

        // Separator
        context.setStrokeColor(UIColor.gray.cgColor)
        context.setLineWidth(0.3)
        context.move(to: CGPoint(x: margin, y: y))
        context.addLine(to: CGPoint(x: pageRect.width - margin, y: y))
        context.strokePath()
        y += 8

        // Two-column layout
        let leftColX = margin
        let rightColX = pageRect.width * 0.55
        let rowHeight: CGFloat = 14

        // Left column: Measurements
        var leftY = y
        ("MEASUREMENTS" as NSString).draw(at: CGPoint(x: leftColX, y: leftY), withAttributes: subheadAttrs)
        leftY += 16

        let measurements: [(String, String, String)] = [
            ("HR", analysis.heartRate, "bpm"),
            ("RR", analysis.rrInterval, "ms"),
            ("P dur", analysis.pDuration, "ms"),
            ("PR", analysis.prInterval, "ms"),
            ("QRS", analysis.qrsDuration, "ms"),
            ("QT", analysis.qtInterval, "ms"),
            ("QTc", analysis.qtCorrected, "ms"),
            ("QTcF", analysis.qtCorrectedF, "ms"),
            ("QTd", analysis.qtDispersion, "ms"),
        ]

        let subColWidth: CGFloat = (rightColX - leftColX - 20) / 2
        for (i, (label, value, unit)) in measurements.enumerated() {
            guard !value.isEmpty else { continue }
            let col = i % 2
            let row = i / 2
            let x = leftColX + CGFloat(col) * subColWidth
            let rowY = leftY + CGFloat(row) * rowHeight

            ("\(label):" as NSString).draw(at: CGPoint(x: x, y: rowY), withAttributes: labelAttrs)
            ("\(value) \(unit)" as NSString).draw(at: CGPoint(x: x + 40, y: rowY), withAttributes: valueAttrs)
        }

        // Right column: Axes
        var rightY = y
        ("AXIS" as NSString).draw(at: CGPoint(x: rightColX, y: rightY), withAttributes: subheadAttrs)
        rightY += 16

        let axes: [(String, String)] = [
            ("P Axis", analysis.pAxis),
            ("QRS Axis", analysis.qrsAxis),
            ("T Axis", analysis.tAxis),
        ]
        for (label, value) in axes {
            guard !value.isEmpty else { continue }
            ("\(label):" as NSString).draw(at: CGPoint(x: rightColX, y: rightY), withAttributes: labelAttrs)
            ("\(value)°" as NSString).draw(at: CGPoint(x: rightColX + 60, y: rightY), withAttributes: valueAttrs)
            rightY += rowHeight
        }

        rightY += 8
        ("VOLTAGE" as NSString).draw(at: CGPoint(x: rightColX, y: rightY), withAttributes: subheadAttrs)
        rightY += 16

        let voltages: [(String, String)] = [
            ("RV1", analysis.rv1), ("SV1", analysis.sv1),
            ("RV5", analysis.rv5), ("SV5", analysis.sv5),
        ]
        for (i, (label, value)) in voltages.enumerated() {
            guard !value.isEmpty else { continue }
            let col = i % 2
            let row = i / 2
            let x = rightColX + CGFloat(col) * 100
            let rowY = rightY + CGFloat(row) * rowHeight
            ("\(label): \(value) mV" as NSString).draw(at: CGPoint(x: x, y: rowY), withAttributes: labelAttrs)
        }

        // Interpretation section
        let measurementRows = CGFloat((measurements.count + 1) / 2)
        let interpY = max(leftY + measurementRows * rowHeight + 12, rightY + 40)

        // Separator
        context.setStrokeColor(UIColor.gray.cgColor)
        context.setLineWidth(0.3)
        context.move(to: CGPoint(x: margin, y: interpY))
        context.addLine(to: CGPoint(x: pageRect.width - margin, y: interpY))
        context.strokePath()

        var iy = interpY + 8
        ("INTERPRETATION" as NSString).draw(at: CGPoint(x: margin, y: iy), withAttributes: subheadAttrs)
        iy += 16

        // Interpretation text in a bordered box
        let boxX = margin
        let boxWidth = pageRect.width - 2 * margin
        let boxHeight: CGFloat = 160

        // Border
        context.setStrokeColor(UIColor.lightGray.cgColor)
        context.setLineWidth(0.5)
        context.stroke(CGRect(x: boxX, y: iy, width: boxWidth, height: boxHeight))

        // Text inside box
        let interpText = analysis.interpretationText.isEmpty
            ? "No interpretation available."
            : analysis.interpretationText
        let interpAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.darkGray
        ]
        let interpRect = CGRect(x: boxX + 6, y: iy + 4, width: boxWidth - 12, height: boxHeight - 8)
        (interpText as NSString).draw(in: interpRect, withAttributes: interpAttrs)

        iy += boxHeight + 8

        // Minnesota codes (if present)
        if !analysis.minnesotaCodes.isEmpty {
            let mnText = "Minnesota Codes: \(analysis.minnesotaCodes.joined(separator: ", "))"
            let mnAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 8),
                .foregroundColor: UIColor.gray
            ]
            (mnText as NSString).draw(at: CGPoint(x: margin, y: iy), withAttributes: mnAttrs)
        }

        // Footer
        drawFooter(info: info, in: pageRect, context: context)
    }

    // MARK: - Footer

    private static func drawFooter(info: RecordingInfo, in pageRect: CGRect, context: CGContext) {
        let footerFont = UIFont.systemFont(ofSize: 7)
        let footerAttrs: [NSAttributedString.Key: Any] = [
            .font: footerFont,
            .foregroundColor: UIColor.gray
        ]

        let y = pageRect.height - margin + 2

        let leftText = "Scale: 25.0 mm/s  10.0 mm/mV"
        (leftText as NSString).draw(
            at: CGPoint(x: margin, y: y),
            withAttributes: footerAttrs
        )

        let lowPassText = info.lowPassFilter > 0 ? "\(info.lowPassFilter) Hz" : "Off"
        let acNotchText = info.acNotchFilter > 0 ? "\(info.acNotchFilter) Hz" : "Off"
        let emgText: String
        switch info.emgFilter {
        case 1: emgText = "Weak"
        case 2: emgText = "Strong"
        default: emgText = "Off"
        }

        let rightText = "LowPass: \(lowPassText)  AC: \(acNotchText)  EMG: \(emgText)"
        let rightSize = (rightText as NSString).size(withAttributes: footerAttrs)
        (rightText as NSString).draw(
            at: CGPoint(x: pageRect.width - margin - rightSize.width, y: y),
            withAttributes: footerAttrs
        )
    }

    // MARK: - Helpers

    private static func filenameDateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd_HHmmss"
        return f.string(from: date)
    }

    private static func pdfMetadata(info: RecordingInfo) -> [String: Any] {
        [
            kCGPDFContextTitle as String: "ECG Report - \(info.patientLastName), \(info.patientFirstName)",
            kCGPDFContextAuthor as String: "Medix",
            kCGPDFContextCreator as String: "Medix iOS App"
        ]
    }
}
