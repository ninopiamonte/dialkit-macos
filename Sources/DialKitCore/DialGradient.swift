import Foundation

public enum DialGradientKind: String, CaseIterable, Sendable {
    case linear
    case radial
    case conic

    public var title: String {
        switch self {
        case .linear: "Linear"
        case .radial: "Radial"
        case .conic: "Angular"
        }
    }
}

public enum DialGradientShape: String, Sendable {
    case circle
    case ellipse
}

public struct DialGradientStop: Hashable, Sendable {
    public var color: String
    public var position: Double

    public init(color: String, position: Double) {
        self.color = color
        self.position = position
    }
}

/// A CSS gradient with all inactive geometry preserved while switching modes,
/// matching DialKit v3's `Gradient` value.
public struct DialGradient: Hashable, Sendable {
    public var kind: DialGradientKind
    public var angle: Double
    public var centerX: Double
    public var centerY: Double
    public var shape: DialGradientShape
    public var stops: [DialGradientStop]

    public init(
        kind: DialGradientKind,
        angle: Double = 90,
        centerX: Double = 50,
        centerY: Double = 50,
        shape: DialGradientShape = .ellipse,
        stops: [DialGradientStop]
    ) {
        self.kind = kind
        self.angle = angle
        self.centerX = centerX
        self.centerY = centerY
        self.shape = shape
        self.stops = stops
    }

    public static let defaultGradient = "linear-gradient(90deg, #2b3a67, #ffcf8b)"

    public var css: String {
        let origin = "at \(DialGradient.formatPosition(centerX))% \(DialGradient.formatPosition(centerY))%"
        let geometry: String
        switch kind {
        case .linear: geometry = "\(DialGradient.formatPosition(angle))deg"
        case .radial: geometry = "\(shape.rawValue) \(origin)"
        case .conic: geometry = "from \(DialGradient.formatPosition(angle))deg \(origin)"
        }
        return "\(kind.rawValue)-gradient(\(geometry), \(DialGradient.stopCSS(stops)))"
    }

    public var rampCSS: String {
        "linear-gradient(90deg, \(DialGradient.stopCSS(stops)))"
    }

    public func color(at position: Double) -> String {
        let clampPosition = DialColorMath.clamp(position, min: 0, max: 100)
        guard let firstAfter = stops.firstIndex(where: { $0.position > clampPosition }) else {
            return stops.last?.color ?? "#000000"
        }
        if firstAfter == 0 { return stops[0].color }
        let a = stops[firstAfter - 1]
        let b = stops[firstAfter]
        if a.position == clampPosition { return a.color }
        guard let left = DialColorMath.parseColor(a.color),
              let right = DialColorMath.parseColor(b.color)
        else { return a.color }
        let span = b.position - a.position
        let t = span > 0 ? (clampPosition - a.position) / span : 0
        let x = DialColorMath.colorToRgb(left)
        let y = DialColorMath.colorToRgb(right)
        let alpha = left.a * (1 - t) + right.a * t
        func mix(_ index: Int) -> Double {
            guard alpha > 0 else { return 0 }
            let l = index == 0 ? x.0 : index == 1 ? x.1 : x.2
            let r = index == 0 ? y.0 : index == 1 ? y.1 : y.2
            return (l * left.a * (1 - t) + r * right.a * t) / alpha
        }
        let mixed = DialColorMath.rgbToColor((mix(0), mix(1), mix(2)), alpha: alpha)
        return DialColorMath.formatColor(mixed, format: .hex)
    }

    public mutating func insertStop(at position: Double) {
        let clamped = DialColorMath.clamp(position, min: 0, max: 100)
        let next = stops.firstIndex(where: { $0.position > clamped }) ?? stops.count
        stops.insert(DialGradientStop(color: color(at: clamped), position: clamped), at: next)
    }

    public mutating func removeSelectedStop(_ selected: Int) -> Int {
        guard stops.count > 2, stops.indices.contains(selected) else { return selected }
        stops.remove(at: selected)
        return min(selected, stops.count - 1)
    }

    public mutating func moveStop(_ index: Int, to position: Double) {
        guard stops.indices.contains(index) else { return }
        let lower = index > 0 ? stops[index - 1].position : 0
        let upper = index + 1 < stops.count ? stops[index + 1].position : 100
        stops[index].position = DialColorMath.clamp(position, min: lower, max: upper)
    }

    private static func formatPosition(_ value: Double) -> String {
        let rounded = (value * 10_000).rounded() / 10_000
        if rounded == 0 { return "0" }
        var text = String(format: "%.4f", rounded)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    private static func stopCSS(_ stops: [DialGradientStop]) -> String {
        stops.map { "\($0.color) \(formatPosition($0.position))%" }.joined(separator: ", ")
    }

    private static func percentage(_ token: String) -> Double? {
        let regex = #"^(?:\d+\.?\d*|\.\d+)%$"#
        guard token.range(of: regex, options: .regularExpression) != nil,
              let value = Double(token.dropLast()),
              value <= 100
        else { return nil }
        return value
    }

    private static func parseCenter(_ text: String) -> (Double, Double)? {
        let parts = text.split(separator: " ").map(String.init)
        guard parts.count == 1 || parts.count == 2 else { return nil }
        func x(_ token: String) -> Double? {
            switch token {
            case "left": 0
            case "right": 100
            case "center": 50
            default: percentage(token)
            }
        }
        func y(_ token: String) -> Double? {
            switch token {
            case "top": 0
            case "bottom": 100
            case "center": 50
            default: percentage(token)
            }
        }
        let a = parts[0]
        let b = parts.count > 1 ? parts[1] : nil
        if (a == "top" || a == "bottom"), b == nil || ["left", "center", "right"].contains(b!) {
            guard let xx = x(b ?? "center"), let yy = y(a) else { return nil }
            return (xx, yy)
        }
        guard let xx = x(a), let yy = y(b ?? "center") else { return nil }
        return (xx, yy)
    }

    private static func splitOuter(_ body: String) -> [String]? {
        var parts: [String] = []
        var start = body.startIndex
        var depth = 0
        var index = body.startIndex
        while index < body.endIndex {
            let char = body[index]
            if char == "(" { depth += 1 }
            if char == ")" {
                depth -= 1
                if depth < 0 { return nil }
            }
            if depth == 0 && char == "," {
                parts.append(String(body[start..<index]).trimmingCharacters(in: .whitespacesAndNewlines))
                start = body.index(after: index)
            }
            index = body.index(after: index)
        }
        parts.append(String(body[start...]).trimmingCharacters(in: .whitespacesAndNewlines))
        return depth == 0 ? parts : nil
    }

    private static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }
        var groups: [String] = []
        for index in 0..<match.numberOfRanges {
            let r = match.range(at: index)
            if r.location == NSNotFound {
                groups.append("")
            } else if let swiftRange = Range(r, in: text) {
                groups.append(String(text[swiftRange]))
            } else {
                groups.append("")
            }
        }
        return groups
    }

    public static func parse(_ value: String) -> DialGradient? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let match = firstMatch(#"^(linear|radial|conic)-gradient\(([\s\S]+)\)$"#, in: trimmed),
              match.count >= 3,
              let kind = DialGradientKind(rawValue: match[1].lowercased())
        else { return nil }
        let body = match[2]
        guard var parts = splitOuter(body), let first = parts.first, !first.isEmpty else { return nil }

        var angle: Double = kind == .linear ? 180 : 0
        var center: (Double, Double) = (50, 50)
        var shape: DialGradientShape = .ellipse
        let header = first.lowercased().replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)

        if kind == .linear {
            let directions = ["to top", "to right", "to bottom", "to left"]
            if let index = directions.firstIndex(of: header) {
                angle = Double(index * 90)
                parts.removeFirst()
            } else if let degrees = DialColorMath.parseCssAngle(header) {
                angle = degrees
                parts.removeFirst()
            }
        } else {
            let pattern = kind == .radial
                ? #"^(?:(circle|ellipse)(?: |$))?(?:at (.+))?$"#
                : #"^(?:from (\S+)(?: |$))?(?:at (.+))?$"#
            if let geometry = firstMatch(pattern, in: header) {
                if kind == .radial, geometry.count > 1, geometry[1] == "circle" { shape = .circle }
                if kind == .conic, geometry.count > 1, !geometry[1].isEmpty {
                    guard let degrees = DialColorMath.parseCssAngle(geometry[1]) else { return nil }
                    angle = degrees
                }
                if geometry.count > 2, !geometry[2].isEmpty {
                    guard let position = parseCenter(geometry[2]) else { return nil }
                    center = position
                }
                parts.removeFirst()
            }
        }
        guard parts.count >= 2 else { return nil }
        if angle < 0 || angle > 360 { angle = DialColorMath.wrapHue(angle) }

        var stops: [DialGradientStop] = []
        var previous = 0
        for (i, part) in parts.enumerated() {
            let suffixMatch = firstMatch(#"\s+(\S+)$"#, in: part)
            var token: String?
            if let suffixMatch, suffixMatch.count > 1, !suffixMatch[1].isEmpty {
                token = suffixMatch[1]
            }
            var explicit: Double?
            if let token, token.hasSuffix("%") {
                explicit = percentage(token)
            }
            if let token, kind == .conic, explicit == nil,
               let degrees = DialColorMath.parseCssAngle(token) {
                explicit = degrees / 360 * 100
            }
            let color: String
            if let token, explicit != nil, let suffix = part.range(of: " " + token, options: .backwards) {
                color = String(part[..<suffix.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                color = part
            }
            guard DialColorMath.parseColor(color) != nil else { return nil }
            let position: Double
            if let explicit {
                position = explicit
            } else if i == 0 {
                position = 0
            } else if i == parts.count - 1 {
                position = 100
            } else {
                position = Double.nan
            }
            if position < 0 || position > 100 { return nil }
            stops.append(DialGradientStop(color: color, position: position))
            if i > 0, position.isFinite {
                let from = stops[previous].position
                if position < from { return nil }
                if i > previous + 1 {
                    for j in (previous + 1)..<i {
                        let fraction = Double(j - previous) / Double(i - previous)
                        stops[j].position = from + (position - from) * fraction
                    }
                }
                previous = i
            }
        }
        return DialGradient(
            kind: kind,
            angle: angle,
            centerX: center.0,
            centerY: center.1,
            shape: shape,
            stops: stops
        )
    }

    public static func isColorValue(_ value: String) -> Bool {
        if value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "transparent" { return false }
        return DialColorMath.parseColor(value) != nil || parse(value) != nil
    }

    public static func acceptsFill(_ value: String, allowGradient: Bool = true) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.range(of: #"^\s*url\s*\("#, options: [.regularExpression, .caseInsensitive]) != nil { return false }
        if trimmed.range(of: #"^\s*[\w-]*gradient\s*\("#, options: [.regularExpression, .caseInsensitive]) != nil {
            return allowGradient && parse(trimmed) != nil
        }
        return true
    }
}

public func dialParseGradient(_ value: String) -> DialGradient? {
    DialGradient.parse(value)
}
