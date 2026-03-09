import SwiftUI
import vhMedicalServices

// MARK: - Hex Color Extension

private extension Color {
    init(hex: UInt, opacity: Double = 1.0) {
        self.init(
            red:   Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8)  & 0xFF) / 255.0,
            blue:  Double( hex        & 0xFF) / 255.0,
            opacity: opacity
        )
    }
}

// MARK: - AppTheme

enum AppTheme: String, CaseIterable, Identifiable {
    case clinicalWhite
    case vitalSigns
    case surgicalSuite
    case radiologyDark
    case pharmacySoft
    case emergencyRed
    case neonatalWarmth
    case labNeutrals
    case cardiacBlue
    case oncologyTeal
    case mentalHealthDusk
    case pathologyEarth

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .clinicalWhite:    return "Clinical White"
        case .vitalSigns:       return "Vital Signs"
        case .surgicalSuite:    return "Surgical Suite"
        case .radiologyDark:    return "Radiology Dark"
        case .pharmacySoft:     return "Pharmacy Soft"
        case .emergencyRed:     return "Emergency Red"
        case .neonatalWarmth:   return "Neonatal Warmth"
        case .labNeutrals:      return "Lab Neutrals"
        case .cardiacBlue:      return "Cardiac Blue"
        case .oncologyTeal:     return "Oncology Teal"
        case .mentalHealthDusk: return "Mental Health Dusk"
        case .pathologyEarth:   return "Pathology Earth"
        }
    }

    var description: String {
        switch self {
        case .clinicalWhite:    return "Crisp whites with cool blue-grey accents"
        case .vitalSigns:       return "Dark background with electric green and amber"
        case .surgicalSuite:    return "Muted greens balanced with neutral greys"
        case .radiologyDark:    return "Near-black base with luminous white-blue"
        case .pharmacySoft:     return "Gentle lavenders and teals"
        case .emergencyRed:     return "High-contrast urgency palette"
        case .neonatalWarmth:   return "Soft, warm tones for patient-facing apps"
        case .labNeutrals:      return "Beige and warm grey laboratory tones"
        case .cardiacBlue:      return "Deep cardiovascular blues"
        case .oncologyTeal:     return "Teal and jade for hope and seriousness"
        case .mentalHealthDusk: return "Muted purples and slate blues"
        case .pathologyEarth:   return "Warm browns and roses from stained slides"
        }
    }

    /// Whether this theme uses a dark background (needs light text)
    var isDark: Bool {
        switch self {
        case .vitalSigns, .radiologyDark, .emergencyRed,
             .mentalHealthDusk, .pathologyEarth, .cardiacBlue:
            return true
        default:
            return false
        }
    }

    /// 5 colors: [background, surface, accent, secondary, contrast]
    var colors: [Color] {
        switch self {
        case .clinicalWhite:
            return [
                Color(hex: 0xFFFFFF),
                Color(hex: 0xEAF0F6),
                Color(hex: 0xA8C4D9),
                Color(hex: 0x4A80A5),
                Color(hex: 0x1A3A5C)
            ]
        case .vitalSigns:
            return [
                Color(hex: 0x0B1120),
                Color(hex: 0x162235),
                Color(hex: 0x00E676),
                Color(hex: 0xFFC107),
                Color(hex: 0xFF5252)
            ]
        case .surgicalSuite:
            return [
                Color(hex: 0xF2F7F5),
                Color(hex: 0xD4E6DF),
                Color(hex: 0x3D7A5E),
                Color(hex: 0x5B9E7F),
                Color(hex: 0xA8C5B8)
            ]
        case .radiologyDark:
            return [
                Color(hex: 0x050A0F),
                Color(hex: 0x0D1B2A),
                Color(hex: 0x112B3C),
                Color(hex: 0x4A9ECA),
                Color(hex: 0xD0ECFF)
            ]
        case .pharmacySoft:
            return [
                Color(hex: 0xE8F4F7),
                Color(hex: 0xC5BBEA),
                Color(hex: 0x6C5B9E),
                Color(hex: 0x9D8EC4),
                Color(hex: 0x3AAFA9)
            ]
        case .emergencyRed:
            return [
                Color(hex: 0x1A0000),
                Color(hex: 0x6B0000),
                Color(hex: 0xC0392B),
                Color(hex: 0xE74C3C),
                Color(hex: 0xFADBD8)
            ]
        case .neonatalWarmth:
            return [
                Color(hex: 0xFDF0E0),
                Color(hex: 0xF7CBB0),
                Color(hex: 0xE8956D),
                Color(hex: 0xC4623A),
                Color(hex: 0x8A3A1F)
            ]
        case .labNeutrals:
            return [
                Color(hex: 0xF5F0E8),
                Color(hex: 0xDDD5C4),
                Color(hex: 0xB0A38D),
                Color(hex: 0x7A6E5F),
                Color(hex: 0x3E3730)
            ]
        case .cardiacBlue:
            return [
                Color(hex: 0x03144D),
                Color(hex: 0x0B2E8A),
                Color(hex: 0x1565C0),
                Color(hex: 0x42A5F5),
                Color(hex: 0xBBDEFB)
            ]
        case .oncologyTeal:
            return [
                Color(hex: 0xB2EEEE),
                Color(hex: 0x5FD3D3),
                Color(hex: 0x006666),
                Color(hex: 0x00A5A5),
                Color(hex: 0x003D3D)
            ]
        case .mentalHealthDusk:
            return [
                Color(hex: 0x1C1A2E),
                Color(hex: 0x2E2A4A),
                Color(hex: 0x5C5498),
                Color(hex: 0x9B94CC),
                Color(hex: 0xD6D2F0)
            ]
        case .pathologyEarth:
            return [
                Color(hex: 0x3B1A1A),
                Color(hex: 0x7B3F3F),
                Color(hex: 0xB87070),
                Color(hex: 0xE0ADAD),
                Color(hex: 0xFAF0F0)
            ]
        }
    }
}

// MARK: - ThemeManager

class ThemeManager: ObservableObject {
    @AppStorage("selectedTheme") private var storedTheme: String = AppTheme.vitalSigns.rawValue
    @AppStorage("facilityName") private var storedFacilityName: String = ""
    @AppStorage("demoDataEnabled") private var storedDemoData: Bool = false
    @AppStorage("lowPassFilter") private var storedLowPass: Int = 70
    @AppStorage("acNotchFilter") private var storedACNotch: Int = 60
    @AppStorage("emgFilter") private var storedEMG: Int = 1
    @AppStorage("minnesotaCodeEnabled") private var storedMinnesotaCode: Bool = false

    var currentTheme: AppTheme {
        get { AppTheme(rawValue: storedTheme) ?? .vitalSigns }
        set {
            storedTheme = newValue.rawValue
            objectWillChange.send()
        }
    }

    var facilityName: String {
        get { storedFacilityName }
        set {
            storedFacilityName = newValue
            objectWillChange.send()
        }
    }

    var demoDataEnabled: Bool {
        get { storedDemoData }
        set {
            storedDemoData = newValue
            objectWillChange.send()
        }
    }

    var minnesotaCodeEnabled: Bool {
        get { storedMinnesotaCode }
        set {
            storedMinnesotaCode = newValue
            objectWillChange.send()
        }
    }

    /// Low-pass filter: 0=Off, 40=40Hz, 70=70Hz, 100=100Hz
    var lowPassFilter: Int {
        get { storedLowPass }
        set {
            storedLowPass = newValue
            vhECGFiltersLib.shared().setFilterFreqLow(kFreqLowType(rawValue: newValue) ?? .lowType_OFF)
            objectWillChange.send()
        }
    }

    /// AC notch filter: 0=Off, 50=50Hz, 60=60Hz
    var acNotchFilter: Int {
        get { storedACNotch }
        set {
            storedACNotch = newValue
            vhECGFiltersLib.shared().setFilterFreqNotch(kFreqNotchType(rawValue: newValue) ?? .notchType_OFF)
            objectWillChange.send()
        }
    }

    /// EMG (smooth) filter: 0=Off, 1=Weak, 2=Strong
    var emgFilter: Int {
        get { storedEMG }
        set {
            storedEMG = newValue
            vhECGFiltersLib.shared().setFilterFreqMooth(kSmoothType(rawValue: newValue) ?? .smoothType_OFF)
            objectWillChange.send()
        }
    }

    /// Apply stored filter values to the SDK on app launch
    func applyStoredFilters() {
        vhECGFiltersLib.shared().setFilterFreqLow(kFreqLowType(rawValue: storedLowPass) ?? .lowType_OFF)
        vhECGFiltersLib.shared().setFilterFreqNotch(kFreqNotchType(rawValue: storedACNotch) ?? .notchType_OFF)
        vhECGFiltersLib.shared().setFilterFreqMooth(kSmoothType(rawValue: storedEMG) ?? .smoothType_OFF)
    }

    // Helper display strings
    var lowPassDisplayName: String {
        switch lowPassFilter {
        case 40: return "40 Hz"
        case 70: return "70 Hz"
        case 100: return "100 Hz"
        default: return "Off"
        }
    }

    var acNotchDisplayName: String {
        switch acNotchFilter {
        case 50: return "50 Hz"
        case 60: return "60 Hz"
        default: return "Off"
        }
    }

    var emgDisplayName: String {
        switch emgFilter {
        case 1: return "Weak"
        case 2: return "Strong"
        default: return "Off"
        }
    }

    // MARK: - Semantic Colors

    /// Main screen backgrounds
    var background: Color { currentTheme.colors[0] }

    /// Cards, tiles, sidebars, secondary backgrounds
    var surface: Color { currentTheme.colors[1] }

    /// Primary buttons, main action color
    var accent: Color { currentTheme.colors[2] }

    /// Secondary buttons, highlights
    var secondary: Color { currentTheme.colors[3] }

    /// Lighter accent, tertiary elements
    var contrast: Color { currentTheme.colors[4] }

    // MARK: - Tile / Button Colors (light → dark gradient)

    /// Lightest tile/button color
    var tileColor1: Color { currentTheme.isDark ? currentTheme.colors[4] : currentTheme.colors[2] }

    /// Mid tile/button color
    var tileColor2: Color { currentTheme.colors[3] }

    /// Darkest tile/button color
    var tileColor3: Color { currentTheme.isDark ? currentTheme.colors[2] : currentTheme.colors[4] }

    // MARK: - Derived Colors

    /// Text on main backgrounds
    var primaryText: Color { currentTheme.isDark ? .white : Color(hex: 0x1A1A1A) }

    /// Subdued text
    var secondaryText: Color { currentTheme.isDark ? .white.opacity(0.7) : .gray }

    /// Caption text
    var captionText: Color { currentTheme.isDark ? .white.opacity(0.6) : Color(.systemGray) }

    /// Text on accent/colored surfaces (always white for readability)
    var textOnAccent: Color { .white }

    /// Status indicators (fixed across themes for medical clarity)
    var statusPositive: Color { .green }
    var statusWarning: Color { .orange }
    var statusError: Color { .red }
}
