import Foundation

/// A color stored in OKLCH, matching DialKit v3's dependency-free CSS color
/// model. L is 0...1, chroma is unbounded, hue is 0..<360 and alpha is 0...1.
public struct DialColor: Hashable, Sendable {
    public var l: Double
    public var c: Double
    public var h: Double
    public var a: Double

    public init(l: Double, c: Double, h: Double, a: Double = 1) {
        self.l = l
        self.c = c
        self.h = h
        self.a = a
    }
}

public enum DialColorFormat: String, CaseIterable, Sendable {
    case hex
    case hsl
    case hsb
    case oklch
    case p3

    public var title: String {
        switch self {
        case .hex: "Hex"
        case .hsl: "HSL"
        case .hsb: "HSB"
        case .oklch: "OKLCH"
        case .p3: "Display P3"
        }
    }
}

public enum DialColorSpace: String, Sendable {
    case srgb
    case p3
}

public enum DialColorMath {
    public typealias RGB = (Double, Double, Double)

    public static func clamp(_ n: Double, min: Double = 0, max: Double = 1) -> Double {
        Swift.max(min, Swift.min(max, n))
    }

    public static func wrapHue(_ h: Double) -> Double {
        let value = h.truncatingRemainder(dividingBy: 360)
        return value < 0 ? value + 360 : value
    }

    private static func multiply(_ m: [[Double]], _ v: RGB) -> RGB {
        let x = m[0][0] * v.0 + m[0][1] * v.1 + m[0][2] * v.2
        let y = m[1][0] * v.0 + m[1][1] * v.1 + m[1][2] * v.2
        let z = m[2][0] * v.0 + m[2][1] * v.1 + m[2][2] * v.2
        return (x, y, z)
    }

    private static func linearize(_ v: Double) -> Double {
        let a = abs(v)
        let sign: Double = v < 0 ? -1 : 1
        return a <= 0.04045 ? v / 12.92 : sign * pow((a + 0.055) / 1.055, 2.4)
    }

    private static func encode(_ v: Double) -> Double {
        let a = abs(v)
        let sign: Double = v < 0 ? -1 : 1
        return a <= 0.0031308 ? 12.92 * v : sign * (1.055 * pow(a, 1.0 / 2.4) - 0.055)
    }

    private static let rgbXYZ: [[Double]] = [
        [0.4123907993, 0.3575843394, 0.1804807884],
        [0.2126390059, 0.7151686788, 0.0721923154],
        [0.0193308187, 0.1191947798, 0.9505321522]
    ]
    private static let p3XYZ: [[Double]] = [
        [0.4865709486, 0.2656676932, 0.1982172852],
        [0.2289745641, 0.6917385218, 0.0792869141],
        [0, 0.0451133819, 1.0439443689]
    ]
    private static let xyzRGB: [[Double]] = [
        [3.2409699419, -1.5373831776, -0.4986107603],
        [-0.9692436363, 1.8759675015, 0.0415550574],
        [0.0556300797, -0.2039769589, 1.0569715142]
    ]
    private static let xyzP3: [[Double]] = [
        [2.4934969119, -0.9313836179, -0.4027107845],
        [-0.8294889696, 1.7626640603, 0.0236246858],
        [0.0358458302, -0.0761723893, 0.9568845240]
    ]
    private static let xyzLMS: [[Double]] = [
        [0.819022438, 0.3619062601, -0.1288737815],
        [0.0329836539, 0.9292868616, 0.0361446664],
        [0.0481771894, 0.2642395318, 0.6335478285]
    ]
    private static let lmsXYZ: [[Double]] = [
        [1.2268798734, -0.5578149966, 0.2813910502],
        [-0.0405757626, 1.1122868294, -0.0717110667],
        [-0.0763729497, -0.421493324, 1.5869240244]
    ]

    public static func rgbToColor(_ rgb: RGB, alpha: Double = 1, space: DialColorSpace = .srgb) -> DialColor {
        let linear = (linearize(rgb.0), linearize(rgb.1), linearize(rgb.2))
        let xyz = multiply(space == .p3 ? p3XYZ : rgbXYZ, linear)
        let lmsRaw = multiply(xyzLMS, xyz)
        let l = cbrt(lmsRaw.0)
        let m = cbrt(lmsRaw.1)
        let s = cbrt(lmsRaw.2)
        let L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s
        let A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s
        let B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
        let c = hypot(A, B)
        return DialColor(
            l: clamp(L),
            c: c < 1e-7 ? 0 : c,
            h: c < 1e-7 ? 0 : wrapHue(atan2(B, A) * 180 / .pi),
            a: clamp(alpha)
        )
    }

    public static func colorToRgb(_ color: DialColor, space: DialColorSpace = .srgb) -> RGB {
        let angle = color.h * .pi / 180
        let a = color.c * cos(angle)
        let b = color.c * sin(angle)
        let lRaw = color.l + 0.3963377774 * a + 0.2158037573 * b
        let mRaw = color.l - 0.1055613458 * a - 0.0638541728 * b
        let sRaw = color.l - 0.0894841775 * a - 1.291485548 * b
        let lms = (lRaw * lRaw * lRaw, mRaw * mRaw * mRaw, sRaw * sRaw * sRaw)
        let xyz = multiply(lmsXYZ, lms)
        let rgb = multiply(space == .p3 ? xyzP3 : xyzRGB, xyz)
        return (encode(rgb.0), encode(rgb.1), encode(rgb.2))
    }

    public static func inGamut(_ color: DialColor, space: DialColorSpace = .srgb) -> Bool {
        let rgb = colorToRgb(color, space: space)
        return rgb.0 >= -0.00001 && rgb.0 <= 1.00001
            && rgb.1 >= -0.00001 && rgb.1 <= 1.00001
            && rgb.2 >= -0.00001 && rgb.2 <= 1.00001
    }

    /// Preserve lightness and hue while reducing chroma to an RGB gamut.
    public static func fitGamut(_ color: DialColor, space: DialColorSpace = .srgb) -> DialColor {
        if inGamut(color, space: space) { return color }
        var lo = 0.0
        var hi = color.c
        for _ in 0..<20 {
            let mid = (lo + hi) / 2
            var sample = color
            sample.c = mid
            if inGamut(sample, space: space) { lo = mid } else { hi = mid }
        }
        var result = color
        result.c = lo
        return result
    }

    public static func maxChroma(l: Double, h: Double, space: DialColorSpace = .srgb) -> Double {
        if l <= 0 || l >= 1 { return 0 }
        return fitGamut(DialColor(l: l, c: 0.5, h: h, a: 1), space: space).c
    }

    public static func colorFormat(_ value: String) -> DialColorFormat {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.hasPrefix("oklch(") { return .oklch }
        if trimmed.hasPrefix("color(display-p3") { return .p3 }
        if trimmed.hasPrefix("hsl(") || trimmed.hasPrefix("hsla(") { return .hsl }
        if trimmed.hasPrefix("hsb(") || trimmed.hasPrefix("hsv(") { return .hsb }
        return .hex
    }

    private static func roundValue(_ value: Double, digits: Int = 4) -> Double {
        let factor = pow(10, Double(digits))
        return (value * factor).rounded() / factor
    }

    private static func formatNumber(_ value: Double, digits: Int = 4) -> String {
        let rounded = roundValue(value, digits: digits)
        if rounded == 0 { return "0" }
        var text = String(format: "%.\(digits)f", rounded)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text
    }

    public static func formatColor(_ color: DialColor, format: DialColorFormat) -> String {
        let alpha = color.a < 1 ? " / \(formatNumber(roundValue(color.a, digits: 4)))" : ""
        switch format {
        case .hsl:
            let hsl = hslComponents(color)
            let h = formatNumber(wrapHue(hsl.h), digits: 2)
            let s = formatNumber(hsl.s * 100, digits: 2)
            let l = formatNumber(hsl.l * 100, digits: 2)
            return "hsl(\(h) \(s)% \(l)%\(alpha))"
        case .hsb:
            let hsb = hsbComponents(color)
            let h = formatNumber(wrapHue(hsb.h), digits: 2)
            let s = formatNumber(hsb.s * 100, digits: 2)
            let b = formatNumber(hsb.b * 100, digits: 2)
            return "hsb(\(h) \(s)% \(b)%\(alpha))"
        case .oklch:
            return "oklch(\(formatNumber(color.l)) \(formatNumber(color.c)) \(formatNumber(color.h, digits: 2))\(alpha))"
        case .p3:
            let rgb = colorToRgb(fitGamut(color, space: .p3), space: .p3)
            let channels = [rgb.0, rgb.1, rgb.2].map { formatNumber(clamp($0), digits: 5) }.joined(separator: " ")
            return "color(display-p3 \(channels)\(alpha))"
        case .hex:
            let rgb = colorToRgb(fitGamut(color, space: .srgb), space: .srgb)
            var bytes = [rgb.0, rgb.1, rgb.2].map { Int((clamp($0) * 255).rounded()) }
            if color.a < 1 { bytes.append(Int((clamp(color.a) * 255).rounded())) }
            return "#" + bytes.map { String(format: "%02x", $0) }.joined()
        }
    }

    public static func hslComponents(_ color: DialColor) -> (h: Double, s: Double, l: Double) {
        let rgb = colorToRgb(fitGamut(color, space: .srgb), space: .srgb)
        let r = clamp(rgb.0)
        let g = clamp(rgb.1)
        let b = clamp(rgb.2)
        let maxC = max(r, g, b)
        let minC = min(r, g, b)
        let d = maxC - minC
        let l = (maxC + minC) / 2
        let s: Double = d == 0 ? 0 : d / max(1e-9, 1 - abs(2 * l - 1))
        var h: Double = 0
        if d > 0 {
            if maxC == r {
                h = 60 * ((g - b) / d).truncatingRemainder(dividingBy: 6)
            } else if maxC == g {
                h = 60 * ((b - r) / d + 2)
            } else {
                h = 60 * ((r - g) / d + 4)
            }
        }
        return (wrapHue(h), clamp(s), clamp(l))
    }

    public static func hsbComponents(_ color: DialColor) -> (h: Double, s: Double, b: Double) {
        let rgb = colorToRgb(fitGamut(color, space: .srgb), space: .srgb)
        let r = clamp(rgb.0)
        let g = clamp(rgb.1)
        let b = clamp(rgb.2)
        let maxC = max(r, g, b)
        let minC = min(r, g, b)
        let d = maxC - minC
        let sat: Double = maxC == 0 ? 0 : d / maxC
        var h: Double = 0
        if d > 0 {
            if maxC == r {
                h = 60 * ((g - b) / d).truncatingRemainder(dividingBy: 6)
            } else if maxC == g {
                h = 60 * ((b - r) / d + 2)
            } else {
                h = 60 * ((r - g) / d + 4)
            }
        }
        return (wrapHue(h), clamp(sat), clamp(maxC))
    }

    private static func parseNumber(_ value: String, percentScale: Double = 1, hue: Bool = false) -> Double? {
        let pattern = #"^([+-]?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?)(%|deg|grad|rad|turn)?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)),
              let numberRange = Range(match.range(at: 1), in: value)
        else { return nil }
        guard let number = Double(value[numberRange]), number.isFinite else { return nil }
        var unit: String?
        if match.range(at: 2).location != NSNotFound,
           let unitRange = Range(match.range(at: 2), in: value) {
            unit = value[unitRange].lowercased()
        }
        if hue {
            switch unit {
            case "rad": return number * 180 / .pi
            case "turn": return number * 360
            case "grad": return number * 0.9
            case nil, "deg": return number
            default: return nil
            }
        }
        if unit == "%" { return number * percentScale / 100 }
        return unit == nil ? number : nil
    }

    /// CSS angles require a unit except for zero. Return degrees without
    /// wrapping stop positions.
    public static func parseCssAngle(_ value: String) -> Double? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let degrees = parseNumber(trimmed, hue: true), degrees.isFinite else { return nil }
        if degrees != 0, trimmed.last?.isLetter != true { return nil }
        return degrees
    }

    /// Parse absolute hex, RGB, HSL, OKLCH and Display P3 colors.
    public static func parseColor(_ value: String) -> DialColor? {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if text == "transparent" { return DialColor(l: 0, c: 0, h: 0, a: 0) }

        if text.hasPrefix("#") {
            let hex = String(text.dropFirst())
            let valid = hex.allSatisfy(\.isHexDigit)
                && (hex.count == 3 || hex.count == 4 || hex.count == 6 || hex.count == 8)
            guard valid else { return nil }
            var expanded = hex
            if hex.count <= 4 {
                expanded = hex.map { "\($0)\($0)" }.joined()
            }
            let bytes = stride(from: 0, to: expanded.count, by: 2).map { offset -> Double in
                let start = expanded.index(expanded.startIndex, offsetBy: offset)
                let end = expanded.index(start, offsetBy: 2)
                return Double(Int(expanded[start..<end], radix: 16) ?? 0) / 255
            }
            return rgbToColor((bytes[0], bytes[1], bytes[2]), alpha: bytes.count > 3 ? bytes[3] : 1)
        }

        guard let open = text.firstIndex(of: "("), text.hasSuffix(")") else { return nil }
        let kind = String(text[..<open])
        guard ["oklch", "rgb", "rgba", "hsl", "hsla", "hsb", "hsv", "color"].contains(kind) else { return nil }
        let bodyStart = text.index(after: open)
        let bodyEnd = text.index(before: text.endIndex)
        var body = String(text[bodyStart..<bodyEnd]).trimmingCharacters(in: .whitespacesAndNewlines)
        let p3 = kind == "color"
        if p3 {
            guard body.hasPrefix("display-p3 ") else { return nil }
            body = String(body.dropFirst("display-p3 ".count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let legacy = body.contains(",")
        if legacy && (p3 || kind == "oklch" || body.contains("/")) { return nil }

        let parts: [String]
        let channels: [String]
        let alphaText: String?
        if legacy {
            parts = body.split(separator: ",", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard parts.count == 3 || parts.count == 4 else { return nil }
            channels = Array(parts.prefix(3))
            alphaText = parts.count == 4 ? parts[3] : nil
        } else {
            let slashParts = body.components(separatedBy: "/")
            guard slashParts.count <= 2 else { return nil }
            channels = slashParts[0].split(whereSeparator: \.isWhitespace).map(String.init)
            alphaText = slashParts.count == 2 ? slashParts[1].trimmingCharacters(in: .whitespacesAndNewlines) : nil
        }
        guard channels.count == 3 else { return nil }
        if legacy && (kind.hasPrefix("rgb")) && channels.contains(where: { $0.hasSuffix("%") }) && !channels.allSatisfy({ $0.hasSuffix("%") }) {
            return nil
        }

        let alpha: Double
        if let alphaText {
            guard let parsed = parseNumber(alphaText) else { return nil }
            alpha = parsed
        } else {
            alpha = 1
        }

        if kind == "oklch" {
            guard let l = parseNumber(channels[0]),
                  let c = parseNumber(channels[1], percentScale: 0.4),
                  let h = parseNumber(channels[2], hue: true)
            else { return nil }
            return DialColor(l: clamp(l), c: max(0, c), h: wrapHue(h), a: clamp(alpha))
        }
        if kind.hasPrefix("hsl") {
            guard let h = parseNumber(channels[0], hue: true),
                  let s = parseNumber(channels[1]),
                  let l = parseNumber(channels[2]),
                  channels[1].hasSuffix("%"), channels[2].hasSuffix("%")
            else { return nil }
            let sat = clamp(s)
            let light = clamp(l)
            let a = sat * min(light, 1 - light)
            func channel(_ n: Double) -> Double {
                let k = (n + wrapHue(h) / 30).truncatingRemainder(dividingBy: 12)
                return light - a * max(-1, min(k - 3, 9 - k, 1))
            }
            return rgbToColor((channel(0), channel(8), channel(4)), alpha: alpha)
        }
        if kind == "hsb" || kind == "hsv" {
            guard let h = parseNumber(channels[0], hue: true),
                  let s = parseNumber(channels[1]),
                  let b = parseNumber(channels[2]),
                  channels[1].hasSuffix("%"), channels[2].hasSuffix("%")
            else { return nil }
            let sat = clamp(s)
            let bri = clamp(b)
            let hue = wrapHue(h)
            let c = bri * sat
            let hPrime = hue / 60
            let x = c * (1 - abs(hPrime.truncatingRemainder(dividingBy: 2) - 1))
            let m = bri - c
            let rgb: RGB
            switch Int(hPrime) % 6 {
            case 0: rgb = (c + m, x + m, m)
            case 1: rgb = (x + m, c + m, m)
            case 2: rgb = (m, c + m, x + m)
            case 3: rgb = (m, x + m, c + m)
            case 4: rgb = (x + m, m, c + m)
            default: rgb = (c + m, m, x + m)
            }
            return rgbToColor(rgb, alpha: alpha)
        }
        let values = channels.map { parseNumber($0, percentScale: p3 ? 1 : 255) }
        guard values.allSatisfy({ $0 != nil }) else { return nil }
        let rgb: RGB
        if p3 {
            rgb = (values[0]!, values[1]!, values[2]!)
        } else {
            rgb = (clamp(values[0]! / 255), clamp(values[1]! / 255), clamp(values[2]! / 255))
        }
        return rgbToColor(rgb, alpha: alpha, space: p3 ? .p3 : .srgb)
    }
}

/// Convenience names used by the public SwiftUI picker.
public func dialParseColor(_ value: String) -> DialColor? {
    DialColorMath.parseColor(value)
}

public func dialFormatColor(_ color: DialColor, format: DialColorFormat) -> String {
    DialColorMath.formatColor(color, format: format)
}
