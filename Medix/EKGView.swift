import SwiftUI
import UIKit
import vhMedicalServices
import CoreBluetooth


// Simple model for patient data
typealias Patient = (name: String, mrn: String)

enum RecordDuration: String, CaseIterable, Identifiable {
    case ten = "10s"
    case thirty = "30s"
    case sixty = "60s"
    case infinite = "\u{221E}"

    var id: String { rawValue }

    /// Seconds shown in UI / used for the recording label.
    var seconds: Int? {
        switch self {
        case .ten: return 10
        case .thirty: return 30
        case .sixty: return 60
        case .infinite: return nil
        }
    }

    /// Actual capture time — adds 1s buffer for the 10s option
    /// so the last 10s always meet the analysis minimum.
    var captureSeconds: Int? {
        switch self {
        case .ten: return 11
        case .thirty: return 30
        case .sixty: return 60
        case .infinite: return nil
        }
    }
}

struct EKGView: View {
    var initialPatient: PatientModel? = nil

    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject private var bt: BluetoothManager
    @EnvironmentObject private var theme: ThemeManager
    @State private var showLeadPicker = false
    @State private var showModal = false
    @State private var showDeviceList = false
    @State private var selectedPatient: PatientModel? = nil
    @State private var leadLayout: ECGLeadLayout = .threeByFour
    @State private var recordDuration: RecordDuration = .ten
    @State private var isRecording = false
    @State private var recordingTimeRemaining: Int = 0
    @State private var recordingElapsed: Int = 0
    @State private var recordingTimer: Timer?
    @Environment(\.modelContext) private var modelContext
    @State private var showSaveError = false
    @State private var saveErrorMessage = ""
    @State private var lastSavedRecording: ECGRecording?
    @State private var showDemoAlert = false
    @State private var showPDFPreview = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                let shortSide = min(geometry.size.width, geometry.size.height)

                VStack(spacing: 0) {
                    // Top Bar
                    HStack(spacing: 10) {
                        Button(action: {
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            Image(systemName: "chevron.left")
                                .font(.body)
                        }

                        Spacer()

                        // Display selected patient or title
                        if let patient = selectedPatient {
                            Text("\(patient.firstName) \(patient.lastName) | MRN: \(patient.mrn) | Age: \(patientAge(patient.dateOfBirth))")
                                .font(.subheadline)
                                .lineLimit(1)
                        } else {
                            Text("EKG Monitor")
                                .font(.subheadline)
                        }

                        Spacer()

                        // Heart rate indicator
                        if bt.isConnected && bt.heartRate > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "heart.fill")
                                    .font(.caption2)
                                    .foregroundColor(theme.statusError)
                                Text("\(bt.heartRate) bpm")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                            }
                        }

                        // Connection status dot – centered over layout button
                        Button {
                            showDeviceList = true
                        } label: {
                            Circle()
                                .fill(bt.isConnected ? theme.statusPositive : theme.statusError)
                                .frame(width: 10, height: 10)
                                .frame(width: min(shortSide * 0.15, 60))
                        }
                    }
                    .padding(.leading)
                    .padding(.trailing, 16)
                    .frame(height: 44)
                    .background(theme.surface)

                    // Main EKG Graph Area
                    if bt.isConnected {
                        EKGRealTimeUIView(layout: leadLayout)
                            .id(leadLayout)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .border(theme.secondaryText, width: 1)
                    } else {
                        VStack(spacing: 12) {
                            Image(systemName: "waveform.path.ecg")
                                .font(.system(size: 48))
                                .foregroundColor(theme.secondaryText)
                            Text("No Device Connected")
                                .font(.headline)
                                .foregroundColor(theme.secondaryText)
                            Button("Connect Device") {
                                showDeviceList = true
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(theme.background)
                    }
                }

                // Floating recording controls – bottom trailing
                VStack(spacing: 8) {
                    let buttonWidth: CGFloat = shortSide * 0.30

                    if !isRecording {
                        HStack(spacing: 4) {
                            ForEach(RecordDuration.allCases) { duration in
                                Button {
                                    recordDuration = duration
                                } label: {
                                    Text(duration.rawValue)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundColor(recordDuration == duration ? theme.textOnAccent : theme.primaryText)
                                        .frame(width: (buttonWidth - 12) / 4)
                                        .padding(.vertical, 12)
                                        .background(
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(recordDuration == duration ? theme.accent : theme.surface)
                                        )
                                }
                            }
                        }
                    }

                    Button(action: {
                        if isRecording {
                            withAnimation(.easeInOut(duration: 0.5)) { stopRecording() }
                        } else {
                            withAnimation(.easeInOut(duration: 0.5)) { startRecording() }
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: isRecording ? "stop.fill" : "record.circle.fill")
                                .font(.title3)
                            if isRecording, let _ = recordDuration.seconds {
                                Text("\(recordingTimeRemaining)")
                                    .fontWeight(.bold)
                            } else if isRecording, recordDuration == .infinite {
                                // Infinite mode: show elapsed, indicate minimum
                                if recordingElapsed < minimumRecordingSeconds {
                                    Text("min \(minimumRecordingSeconds - recordingElapsed)s")
                                        .fontWeight(.bold)
                                } else {
                                    Text("\(recordingElapsed)s")
                                        .fontWeight(.bold)
                                }
                            } else if !isRecording {
                                Text("Record")
                                    .fontWeight(.bold)
                            }
                        }
                        .foregroundColor(theme.textOnAccent)
                        .frame(width: isRecording ? buttonWidth * 0.6 : buttonWidth)
                        .padding(.vertical, 20)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(isRecording
                                    ? theme.statusError
                                    : (selectedPatient == nil ? theme.secondaryText : theme.accent))
                        )
                        .shadow(color: theme.background.opacity(0.3), radius: 4, x: 0, y: 2)
                    }
                    .disabled(isRecording ? !canStopRecording : selectedPatient == nil)
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

                // Floating action buttons – right side
                VStack(spacing: 12) {
                    // Lead layout picker
                    let floatingBtnSize = min(shortSide * 0.15, 60)

                    Button {
                        withAnimation { showLeadPicker.toggle() }
                    } label: {
                        Image(systemName: "square.grid.3x3")
                            .font(.title3)
                            .foregroundColor(theme.textOnAccent)
                            .frame(width: floatingBtnSize, height: floatingBtnSize)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(theme.accent)
                            )
                            .shadow(color: theme.background.opacity(0.3), radius: 4, x: 0, y: 2)
                    }

                    if showLeadPicker {
                        VStack(spacing: 4) {
                            ForEach(ECGLeadLayout.allCases) { option in
                                Button {
                                    leadLayout = option
                                    withAnimation { showLeadPicker = false }
                                } label: {
                                    Text(option.rawValue)
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(leadLayout == option ? theme.textOnAccent : theme.primaryText)
                                        .frame(width: floatingBtnSize, height: floatingBtnSize * 0.75)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(leadLayout == option ? theme.accent : theme.surface)
                                        )
                                }
                            }
                        }
                        .shadow(color: theme.background.opacity(0.3), radius: 4, x: 0, y: 2)
                    }

                    // Export button
//                    Button {
//                        print("Export tapped")
//                    } label: {
//                        Image(systemName: "square.and.arrow.up")
//                            .font(.title3)
//                            .foregroundColor(theme.textOnAccent)
//                            .frame(width: 48, height: 48)
//                            .background(
//                                RoundedRectangle(cornerRadius: 14)
//                                    .fill(theme.secondary)
//                            )
//                            .shadow(color: theme.background.opacity(0.3), radius: 4, x: 0, y: 2)
//                    }

                    // Analyze button
//                    Button {
//                        print("Analyze tapped")
//                    } label: {
//                        Image(systemName: "waveform.path.ecg.rectangle")
//                            .font(.title3)
//                            .foregroundColor(theme.textOnAccent)
//                            .frame(width: 48, height: 48)
//                            .background(
//                                RoundedRectangle(cornerRadius: 14)
//                                    .fill(theme.surface)
//                            )
//                            .shadow(color: theme.background.opacity(0.3), radius: 4, x: 0, y: 2)
//                    }
                }
                .padding(.trailing, 16)
                .padding(.top, 60)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        // Show patient search on load, or use pre-selected patient
        .onAppear {
            if let patient = initialPatient {
                selectedPatient = patient
                if !bt.isConnected {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showDeviceList = true
                    }
                }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showModal = true
                }
            }
        }
        // Patient search modal
        .sheet(isPresented: $showModal, onDismiss: {
            // After patient is selected, show device search if not connected
            if selectedPatient != nil && !bt.isConnected {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showDeviceList = true
                }
            }
        }) {
            PatientSearchModal { patient in
                selectedPatient = patient
                showModal = false
            }
            .environmentObject(theme)
        }
        // Device search modal
        .sheet(isPresented: $showDeviceList) {
            DeviceListModal()
                .environmentObject(bt)
                .environmentObject(theme)
        }
        .navigationBarHidden(true)
        .fullScreenCover(isPresented: $showPDFPreview, onDismiss: {
            presentationMode.wrappedValue.dismiss()
        }) {
            if let recording = lastSavedRecording {
                PDFPreviewView(recording: recording)
            }
        }
        .alert("Error", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveErrorMessage)
        }
        .alert("Connection Error", isPresented: $bt.showConnectionError) {
            Button("Send Report") {
                sendErrorReport()
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text(bt.connectionError ?? "An unexpected connection error occurred.")
        }
        .alert("Demo Mode", isPresented: $showDemoAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("PDF recording is not available in demo mode. Connect a real device to save ECG recordings.")
        }
    }

    private func sendErrorReport() {
        let device = bt.lastConnectedDeviceName ?? "Unknown"
        let error = bt.connectionError ?? "Unknown error"
        let iosVersion = UIDevice.current.systemVersion
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
        let deviceModel = UIDevice.current.model
        let timestamp = ISO8601DateFormatter().string(from: Date())

        let subject = "Medix Connection Error Report - \(device)"
        let body = """
        Device Name: \(device)
        Error: \(error)
        Date/Time: \(timestamp)
        iOS Version: \(iosVersion)
        Device Model: \(deviceModel)
        App Version: \(appVersion)
        Sampling Rate: \(bt.samplingRate)
        """

        let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let mailtoString = "mailto:support@ekgenius.com?subject=\(encodedSubject)&body=\(encodedBody)"

        if let url = URL(string: mailtoString) {
            UIApplication.shared.open(url)
        }
    }

    private func patientAge(_ dob: Date) -> Int {
        Calendar.current.dateComponents([.year], from: dob, to: Date()).year ?? 0
    }

    /// Minimum seconds of recorded data before manual stop is allowed.
    private let minimumRecordingSeconds = 10

    /// Whether enough data has been captured to allow stopping.
    private var canStopRecording: Bool {
        recordingElapsed >= minimumRecordingSeconds
    }

    private func startRecording() {
        guard selectedPatient != nil else { return }

        isRecording = true
        recordingElapsed = 0
        recordingTimer?.invalidate()
        ECGViewManager.shared.startBuffering()

        if let captureTime = recordDuration.captureSeconds,
           let displayTime = recordDuration.seconds {
            // For 10s: captureTime=11, displayTime=10.
            // The extra second is a silent buffer at the start.
            recordingTimeRemaining = displayTime
            var ticksLeft = captureTime
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
                recordingElapsed += 1
                ticksLeft -= 1
                // Only decrement the visible countdown after the buffer ticks
                let bufferTicks = captureTime - displayTime
                if recordingElapsed > bufferTicks {
                    recordingTimeRemaining = max(ticksLeft, 0)
                }
                if ticksLeft <= 0 {
                    stopRecording()
                }
            }
        } else {
            // Infinite mode — track elapsed seconds
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
                recordingElapsed += 1
            }
        }
    }

    private func stopRecording() {
        let selectedDuration = recordDuration
        isRecording = false
        recordingTimer?.invalidate()
        recordingTimer = nil
        recordingTimeRemaining = 0
        recordingElapsed = 0

        let rawData = ECGViewManager.shared.stopBuffering()

        if bt.isDemoMode {
            showDemoAlert = true
            return
        }

        guard let rawData = rawData,
              let patient = selectedPatient else {
            return
        }

        let recordingDate = Date()
        let durationSeconds = selectedDuration.seconds
        let samplingRate = bt.samplingRate

        // Trim to the last N seconds when capture time exceeds display time
        // (e.g. 10s option captures 11s, we keep the last 10s)
        let ecgData: [[NSNumber]]
        if let displaySeconds = selectedDuration.seconds,
           let captureSeconds = selectedDuration.captureSeconds,
           captureSeconds > displaySeconds {
            let samplesToKeep = displaySeconds * samplingRate
            ecgData = rawData.map { lead in
                if lead.count > samplesToKeep {
                    return Array(lead.suffix(samplesToKeep))
                }
                return lead
            }
        } else {
            ecgData = rawData
        }

        let heartRate = bt.heartRate

        let pdfLayout: ECGPDFGenerator.PDFLeadLayout
        switch leadLayout {
        case .threeByFour: pdfLayout = .threeByFour
        case .sixByTwo: pdfLayout = .sixByTwo
        case .twelveByOne, .limbLeads: pdfLayout = .twelveByOne
        }

        let info = ECGPDFGenerator.RecordingInfo(
            patientFirstName: patient.firstName,
            patientLastName: patient.lastName,
            patientMRN: patient.mrn,
            dateOfBirth: patient.dateOfBirth,
            recordingDate: recordingDate,
            durationSeconds: durationSeconds,
            samplingRate: samplingRate,
            heartRate: heartRate,
            leadLayout: pdfLayout,
            facilityName: theme.facilityName,
            lowPassFilter: theme.lowPassFilter,
            acNotchFilter: theme.acNotchFilter,
            emgFilter: theme.emgFilter
        )

        let patientAge = Calendar.current.dateComponents(
            [.year], from: patient.dateOfBirth, to: Date()
        ).year ?? 0
        let patientGender = patient.gender
        let includeMinnesotaCodes = theme.minnesotaCodeEnabled

        DispatchQueue.global(qos: .userInitiated).async {
            // Run ECG analysis
            let analysisResult = ECGAnalysisService.analyze(
                ecgData: ecgData,
                samplingRate: samplingRate,
                patientAge: patientAge,
                patientGender: patientGender,
                includeMinnesotaCodes: includeMinnesotaCodes
            )

            // Generate PDF with analysis results
            let relativePath = ECGPDFGenerator.generatePDF(
                ecgData: ecgData,
                info: info,
                analysisResult: analysisResult
            )

            DispatchQueue.main.async {
                guard let path = relativePath else {
                    saveErrorMessage = "Failed to generate PDF."
                    showSaveError = true
                    return
                }

                let recording = ECGRecording(
                    patientMRN: patient.mrn,
                    patientFirstName: patient.firstName,
                    patientLastName: patient.lastName,
                    recordingDate: recordingDate,
                    durationSeconds: durationSeconds,
                    pdfFilePath: path,
                    uploaded: false,
                    analysisHeartRate: analysisResult.succeeded ? analysisResult.heartRate : nil,
                    analysisQRSDuration: analysisResult.succeeded ? analysisResult.qrsDuration : nil,
                    analysisPRInterval: analysisResult.succeeded ? analysisResult.prInterval : nil,
                    analysisQTc: analysisResult.succeeded ? analysisResult.qtCorrected : nil,
                    analysisQRSAxis: analysisResult.succeeded ? analysisResult.qrsAxis : nil,
                    analysisInterpretation: analysisResult.succeeded ? analysisResult.interpretationText : nil,
                    analysisPerformed: true,
                    analysisSucceeded: analysisResult.succeeded
                )
                modelContext.insert(recording)
                lastSavedRecording = recording
                showPDFPreview = true
            }
        }
    }
}

struct MenuButton: View {
    @EnvironmentObject private var theme: ThemeManager
    let title: String
    let color: Color

    var body: some View {
        Button(action: { print("\(title) tapped") }) {
            Text(title)
                .fontWeight(.bold)
                .foregroundColor(theme.textOnAccent)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(color)
                .cornerRadius(10)
        }
    }
}



