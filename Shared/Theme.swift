import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case lavender, sunset, mint, sand, night

    var id: String { rawValue }

    var name: String {
        switch self {
        case .lavender: return "Лаванда"
        case .sunset: return "Захід сонця"
        case .mint: return "М'ята"
        case .sand: return "Пісок"
        case .night: return "Ніч"
        }
    }

    var gradient: [Color] {
        switch self {
        case .lavender: return [Color(hex: 0x4F5BD5), Color(hex: 0x8E44C9)]
        case .sunset: return [Color(hex: 0xFF8A5B), Color(hex: 0xE9488A)]
        case .mint: return [Color(hex: 0x2BC0A4), Color(hex: 0x1E7F9E)]
        case .sand: return [Color(hex: 0xFAF1E4), Color(hex: 0xEBD3B8)]
        case .night: return [Color(hex: 0x1C1C26), Color(hex: 0x33344A)]
        }
    }

    /// Main text color on top of the gradient.
    var text: Color {
        switch self {
        case .sand: return Color(hex: 0x3B2F25)
        default: return .white
        }
    }

    /// Color for the word itself (a highlight on the darker themes).
    var highlight: Color {
        switch self {
        case .night: return Color(hex: 0xFFC857)
        case .sand: return Color(hex: 0x9A5B25)
        default: return .white
        }
    }

    /// Tint for buttons and controls in the app.
    var accent: Color {
        switch self {
        case .lavender: return Color(hex: 0x5B5BD6)
        case .sunset: return Color(hex: 0xD0466C)
        case .mint: return Color(hex: 0x127F6E)
        case .sand: return Color(hex: 0xA0612C)
        case .night: return Color(hex: 0x9A6B00)
        }
    }

    var background: LinearGradient {
        LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
