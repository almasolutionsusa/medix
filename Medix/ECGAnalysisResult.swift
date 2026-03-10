import Foundation
import vhMedicalServices
import vhEcgServiceRest

/// Pure-Swift representation of ECG analysis results, decoupled from SDK types.
struct ECGAnalysisResult {
    // MARK: - Global Measurements
    let heartRate: String
    let rrInterval: String
    let qrsDuration: String
    let prInterval: String
    let pDuration: String
    let qtInterval: String
    let qtCorrected: String       // Bazett QTc
    let qtCorrectedF: String      // Fridericia QTcF
    let qtDispersion: String      // QTd
    let pAxis: String
    let qrsAxis: String
    let tAxis: String
    let rv1: String
    let rv5: String
    let sv1: String
    let sv5: String

    // MARK: - Interpretation
    let interpretationCodes: [String]
    let minnesotaCodes: [String]
    let interpretationText: String

    // MARK: - Status
    let succeeded: Bool
    let errorMessage: String?
}

extension ECGAnalysisResult {

    /// Creates an ECGAnalysisResult from the SDK's AnalysisResult.
    static func from(
        sdkResult: AnalysisResult,
        includeMinnesotaCodes: Bool
    ) -> ECGAnalysisResult {
        if let error = sdkResult.error, !error.isEmpty {
            return .failure(error)
        }

        // The measurement array's first element contains the merged global measurements
        let mergedDict: [String: String]
        if let measurementArray = sdkResult.measurement,
           let first = measurementArray.first {
            mergedDict = first
        } else {
            mergedDict = [:]
        }

        let codes = sdkResult.autoInterpretationCodes ?? []
        let minnesota = sdkResult.minnesotaCodes ?? []

        // Convert numeric codes to human-readable text
        let interpretationText: String
        if includeMinnesotaCodes && !minnesota.isEmpty {
            interpretationText = vhECGCodesLib.shared()
                .withInterpretationCodes(codes, withMinnesotaCodes: minnesota)
        } else {
            interpretationText = vhECGCodesLib.shared()
                .withInterpretationCodes(codes)
        }

        return ECGAnalysisResult(
            heartRate: sdkResult.heartBeatRate ?? mergedDict["HR"] ?? "",
            rrInterval: mergedDict["RR"] ?? "",
            qrsDuration: mergedDict["QRS"] ?? "",
            prInterval: mergedDict["PR"] ?? "",
            pDuration: mergedDict["Pd"] ?? "",
            qtInterval: mergedDict["QT"] ?? "",
            qtCorrected: mergedDict["QTc"] ?? "",
            qtCorrectedF: mergedDict["QTcF"] ?? "",
            qtDispersion: mergedDict["QTd"] ?? "",
            pAxis: mergedDict["Paxis"] ?? "",
            qrsAxis: mergedDict["QRSaxis"] ?? "",
            tAxis: mergedDict["Taxis"] ?? "",
            rv1: mergedDict["RV1"] ?? "",
            rv5: mergedDict["RV5"] ?? "",
            sv1: mergedDict["SV1"] ?? "",
            sv5: mergedDict["SV5"] ?? "",
            interpretationCodes: codes,
            minnesotaCodes: minnesota,
            interpretationText: interpretationText,
            succeeded: true,
            errorMessage: nil
        )
    }

    /// Returns a failure result with the given message.
    static func failure(_ message: String) -> ECGAnalysisResult {
        ECGAnalysisResult(
            heartRate: "", rrInterval: "", qrsDuration: "",
            prInterval: "", pDuration: "", qtInterval: "",
            qtCorrected: "", qtCorrectedF: "", qtDispersion: "",
            pAxis: "", qrsAxis: "", tAxis: "",
            rv1: "", rv5: "", sv1: "", sv5: "",
            interpretationCodes: [], minnesotaCodes: [],
            interpretationText: "",
            succeeded: false,
            errorMessage: message
        )
    }
}
