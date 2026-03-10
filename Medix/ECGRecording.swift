import Foundation
import SwiftData

@Model
final class ECGRecording: Identifiable {
    var id: UUID
    var patientMRN: String
    var patientFirstName: String
    var patientLastName: String
    var recordingDate: Date
    var durationSeconds: Int?
    var pdfFilePath: String
    var uploaded: Bool

    // Analysis fields (optional for backward compatibility)
    var analysisHeartRate: String?
    var analysisQRSDuration: String?
    var analysisPRInterval: String?
    var analysisQTc: String?
    var analysisQRSAxis: String?
    var analysisInterpretation: String?
    var analysisPerformed: Bool?
    var analysisSucceeded: Bool?

    init(
        id: UUID = UUID(),
        patientMRN: String,
        patientFirstName: String,
        patientLastName: String,
        recordingDate: Date,
        durationSeconds: Int?,
        pdfFilePath: String,
        uploaded: Bool = false,
        analysisHeartRate: String? = nil,
        analysisQRSDuration: String? = nil,
        analysisPRInterval: String? = nil,
        analysisQTc: String? = nil,
        analysisQRSAxis: String? = nil,
        analysisInterpretation: String? = nil,
        analysisPerformed: Bool? = false,
        analysisSucceeded: Bool? = false
    ) {
        self.id = id
        self.patientMRN = patientMRN
        self.patientFirstName = patientFirstName
        self.patientLastName = patientLastName
        self.recordingDate = recordingDate
        self.durationSeconds = durationSeconds
        self.pdfFilePath = pdfFilePath
        self.uploaded = uploaded
        self.analysisHeartRate = analysisHeartRate
        self.analysisQRSDuration = analysisQRSDuration
        self.analysisPRInterval = analysisPRInterval
        self.analysisQTc = analysisQTc
        self.analysisQRSAxis = analysisQRSAxis
        self.analysisInterpretation = analysisInterpretation
        self.analysisPerformed = analysisPerformed
        self.analysisSucceeded = analysisSucceeded
    }
}
