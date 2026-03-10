import Foundation
import vhMedicalServices

/// Encapsulates ECG analysis using the vhECGServiceRestLib SDK wrapper.
/// All methods run synchronously and should be called on a background queue.
final class ECGAnalysisService {

    /// Minimum seconds of ECG data required for analysis.
    static let minimumDurationSeconds: Double = 10.0

    /// Analyzes ECG data and returns a Swift-native result.
    ///
    /// - Parameters:
    ///   - ecgData: 12-lead ECG data ([[NSNumber]], 12 × N samples)
    ///   - samplingRate: Sampling rate in Hz
    ///   - patientAge: Patient age in years
    ///   - patientGender: Gender string ("Male", "Female", or "Other")
    ///   - includeMinnesotaCodes: Whether to include Minnesota codes in interpretation text
    /// - Returns: ECGAnalysisResult with measurements and interpretation
    static func analyze(
        ecgData: [[NSNumber]],
        samplingRate: Int,
        patientAge: Int,
        patientGender: String,
        includeMinnesotaCodes: Bool
    ) -> ECGAnalysisResult {
        guard ecgData.count == 12, !ecgData[0].isEmpty else {
            return .failure("Invalid ECG data: expected 12 leads with samples")
        }

        let durationSeconds = Double(ecgData[0].count) / Double(samplingRate)
        guard durationSeconds >= minimumDurationSeconds else {
            return .failure(
                "Recording too short for analysis (\(String(format: "%.1f", durationSeconds))s). " +
                "Minimum \(Int(minimumDurationSeconds))s required."
            )
        }

        // Validate/trim data to prevent crashes from invalid lengths
        let checkedData = vhECGServiceRestLib.checkECGData(ecgData, rate: Float(samplingRate))

        guard checkedData.count == 12, !checkedData[0].isEmpty else {
            return .failure("Data validation failed")
        }

        // Map gender string to SDK expected format
        let genderString: String
        switch patientGender.lowercased() {
        case "male", "m": genderString = "Male"
        case "female", "f": genderString = "Female"
        default: genderString = "Unknown"
        }

        // Run analysis
        let result = vhECGServiceRestLib.shareId().analyze(
            withData: checkedData,
            sampling: samplingRate,
            age: patientAge,
            ageUnit: "year",
            gender: genderString,
            newBornMode: 0,
            backRecording: false
        )

        return ECGAnalysisResult.from(
            sdkResult: result,
            includeMinnesotaCodes: includeMinnesotaCodes
        )
    }
}
