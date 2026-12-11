/// Platform-independent sRGB color. The app converts it to a SwiftUI `Color`.
public struct RGBAColor: Hashable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double
    public let alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = Self.clamp(red)
        self.green = Self.clamp(green)
        self.blue = Self.clamp(blue)
        self.alpha = Self.clamp(alpha)
    }

    /// Parses `#RGB`, `#RRGGBB` or `#RRGGBBAA` (the leading `#` is optional).
    public init?(hex: String) {
        var digits = Substring(hex)
        if digits.hasPrefix("#") { digits = digits.dropFirst() }
        guard digits.allSatisfy(\.isHexDigit) else { return nil }

        switch digits.count {
        case 3:
            let expanded = digits.map { "\($0)\($0)" }.joined()
            guard let value = UInt32(expanded, radix: 16) else { return nil }
            self.init(rgb: value, alpha: 0xFF)
        case 6:
            guard let value = UInt32(digits, radix: 16) else { return nil }
            self.init(rgb: value, alpha: 0xFF)
        case 8:
            guard let value = UInt32(digits, radix: 16) else { return nil }
            self.init(rgb: value >> 8, alpha: value & 0xFF)
        default:
            return nil
        }
    }

    /// Uppercase `#RRGGBB`, or `#RRGGBBAA` when not fully opaque.
    public var hexString: String {
        let components = [red, green, blue] + (alpha < 1 ? [alpha] : [])
        return "#" + components.map { Self.twoDigitHex(Int(($0 * 255).rounded())) }.joined()
    }

    private init(rgb: UInt32, alpha: UInt32) {
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255,
            alpha: Double(alpha) / 255
        )
    }

    private static func clamp(_ value: Double) -> Double { min(max(value, 0), 1) }

    private static func twoDigitHex(_ value: Int) -> String {
        let text = String(value, radix: 16, uppercase: true)
        return text.count == 1 ? "0" + text : text
    }
}

extension RGBAColor {
    /// Force-unwrapping initializer for compile-time constant palettes.
    /// The catalog tests verify every constant, so a typo fails CI, not the user.
    static func constant(_ hex: String) -> RGBAColor {
        guard let color = RGBAColor(hex: hex) else {
            preconditionFailure("Invalid color constant: \(hex)")
        }
        return color
    }
}
