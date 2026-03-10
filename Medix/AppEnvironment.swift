import Foundation

enum AppEnvironment: String, CaseIterable, Identifiable {
    case development
    case production

    var id: String { rawValue }

    var baseURL: String {
        switch self {
        case .development: return "https://dev-api.example.com"
        case .production: return "https://api.example.com"
        }
    }

    var displayName: String {
        switch self {
        case .development: return "Development"
        case .production: return "Production"
        }
    }
}
