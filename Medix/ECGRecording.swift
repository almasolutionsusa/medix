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

    init(
        id: UUID = UUID(),
        patientMRN: String,
        patientFirstName: String,
        patientLastName: String,
        recordingDate: Date,
        durationSeconds: Int?,
        pdfFilePath: String,
        uploaded: Bool = false
    ) {
        self.id = id
        self.patientMRN = patientMRN
        self.patientFirstName = patientFirstName
        self.patientLastName = patientLastName
        self.recordingDate = recordingDate
        self.durationSeconds = durationSeconds
        self.pdfFilePath = pdfFilePath
        self.uploaded = uploaded
    }
}
