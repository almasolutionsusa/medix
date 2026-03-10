import SwiftUI
import SwiftData
import PDFKit

struct RecordingHistoryView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Query(sort: \ECGRecording.recordingDate, order: .reverse)
    private var recordings: [ECGRecording]

    @State private var selectedRecording: ECGRecording?

    var body: some View {
        List {
            if recordings.isEmpty {
                ContentUnavailableView {
                    Label("No Recordings", systemImage: "waveform.path.ecg")
                } description: {
                    Text("Completed ECG recordings will appear here.")
                }
            } else {
                ForEach(recordings) { recording in
                    Button {
                        selectedRecording = recording
                    } label: {
                        RecordingRow(recording: recording)
                    }
                }
            }
        }
        .navigationTitle("Recording History")
        .fullScreenCover(item: $selectedRecording) { recording in
            PDFPreviewView(recording: recording)
                .ignoresSafeArea()
        }
    }
}

// MARK: - Row View

struct RecordingRow: View {
    @EnvironmentObject private var theme: ThemeManager
    let recording: ECGRecording

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(recording.patientLastName), \(recording.patientFirstName)")
                    .font(.headline)
                Text("MRN: \(recording.patientMRN)")
                    .font(.subheadline)
                    .foregroundColor(theme.secondaryText)
                HStack {
                    Text(recording.recordingDate, style: .date)
                    Text(recording.recordingDate, style: .time)
                }
                .font(.caption)
                .foregroundColor(theme.captionText)

                if let dur = recording.durationSeconds {
                    Text("Duration: \(dur)s")
                        .font(.caption2)
                        .foregroundColor(theme.captionText)
                }

                // Analysis summary
                if recording.analysisSucceeded == true {
                    HStack(spacing: 8) {
                        if let hr = recording.analysisHeartRate, !hr.isEmpty {
                            Label("\(hr) bpm", systemImage: "heart.fill")
                                .font(.caption2)
                                .foregroundColor(theme.statusError)
                        }
                        if let qrs = recording.analysisQRSDuration, !qrs.isEmpty {
                            Text("QRS: \(qrs)ms")
                                .font(.caption2)
                                .foregroundColor(theme.captionText)
                        }
                        if let qtc = recording.analysisQTc, !qtc.isEmpty {
                            Text("QTc: \(qtc)ms")
                                .font(.caption2)
                                .foregroundColor(theme.captionText)
                        }
                    }

                    if let interpretation = recording.analysisInterpretation,
                       !interpretation.isEmpty {
                        Text(interpretation)
                            .font(.caption2)
                            .foregroundColor(theme.secondaryText)
                            .lineLimit(2)
                    }
                } else if recording.analysisPerformed == true {
                    Text("Analysis unavailable")
                        .font(.caption2)
                        .foregroundColor(theme.captionText)
                }
            }

            Spacer()

            VStack(spacing: 4) {
                if recording.analysisSucceeded == true {
                    Image(systemName: "waveform.path.ecg")
                        .foregroundColor(theme.statusPositive)
                        .font(.caption)
                }
                Image(systemName: recording.uploaded ? "checkmark.icloud.fill" : "icloud.slash")
                    .foregroundColor(recording.uploaded ? theme.statusPositive : theme.statusWarning)
                    .font(.title3)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - PDF Preview (Full Screen with Share)

struct PDFPreviewView: View {
    let recording: ECGRecording
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PDFKitView(url: ECGPDFGenerator.pdfFileURL(relativePath: recording.pdfFilePath))
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(
                    "\(recording.patientLastName), \(recording.patientFirstName)"
                )
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { dismiss() }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        ShareLink(
                            item: ECGPDFGenerator.pdfFileURL(
                                relativePath: recording.pdfFilePath
                            )
                        )
                    }
                }
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.document = PDFDocument(url: url)
        return pdfView
    }

    func updateUIView(_ uiView: PDFView, context: Context) {}
}
