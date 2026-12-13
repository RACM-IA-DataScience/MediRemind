import SwiftUI

/// Paleta de colores centralizada de MediRemind (armonía complementaria Púrpura Real + Verde Esmeralda).
/// Equivalente directo a `ui/theme/Color.kt` en la versión de Android.
enum AppColors {
    static let primary = Color(hex: "#6D28D9")       // Púrpura Real moderno
    static let primaryDark = Color(hex: "#4C1D95")   // Violeta Profundo
    static let accent = Color(hex: "#10B981")        // Verde Esmeralda vibrante
    static let light = Color(hex: "#EDE9FE")         // Lavanda suave

    static let pillTaken = Color(hex: "#2E7D32")
    static let pillSkipped = Color(hex: "#C62828")
    static let pillPending = Color(hex: "#EF6C00")

    static let stockLow = Color(hex: "#D32F2F")
    static let stockGood = Color(hex: "#388E3C")
}

extension Color {
    /// Inicializa un `Color` de SwiftUI desde una cadena hexadecimal como `"#6D28D9"`.
    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&int)

        let r, g, b, a: UInt64
        switch sanitized.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 109, 40, 217)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}
