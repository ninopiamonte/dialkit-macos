import Foundation

/// A sorted pair of values tuned with a range control, matching DialKit v3's
/// `[start, end]` range value. Encodes as a two-element JSON array so Copy and
/// the inspector export in the same shape as the web package.
public struct DialRange: Hashable, Codable, Sendable {
    public var start: Double
    public var end: Double

    public init(_ start: Double, _ end: Double) {
        if start <= end {
            self.start = start
            self.end = end
        } else {
            self.start = end
            self.end = start
        }
    }

    public init(start: Double, end: Double) {
        self.init(start, end)
    }

    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let first = try container.decode(Double.self)
        let second = try container.decode(Double.self)
        self.init(first, second)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(start)
        try container.encode(end)
    }
}

/// A 2–4 axis vector tuned with a vector control, matching DialKit v3's
/// numeric tuple. Encodes as a JSON array of its coordinates.
public struct DialVector: Hashable, Codable, Sendable {
    public var values: [Double]

    public init(_ values: [Double]) {
        self.values = DialVector.sanitized(values)
    }

    public init(_ values: Double...) {
        self.values = DialVector.sanitized(values)
    }

    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var decoded: [Double] = []
        while !container.isAtEnd {
            decoded.append(try container.decode(Double.self))
        }
        self.values = DialVector.sanitized(decoded)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        for value in values {
            try container.encode(value)
        }
    }

    public var count: Int { values.count }
    public var x: Double { values.count > 0 ? values[0] : 0 }
    public var y: Double { values.count > 1 ? values[1] : 0 }
    public var z: Double { values.count > 2 ? values[2] : 0 }
    public var w: Double { values.count > 3 ? values[3] : 0 }

    public subscript(index: Int) -> Double {
        get { values[index] }
        set {
            guard values.indices.contains(index) else { return }
            values[index] = newValue.isFinite ? newValue : values[index]
        }
    }

    private static func sanitized(_ input: [Double]) -> [Double] {
        var values = input.map { $0.isFinite ? $0 : 0 }
        if values.count > 4 { values = Array(values.prefix(4)) }
        while values.count < 2 { values.append(0) }
        return values
    }
}

extension DialVector {
    /// Update one axis, keeping proportions when linked (or applying a shared
    /// offset when the edited axis starts at zero), matching DialKit v3.
    public func updating(axis: Int, to newValue: Double, linked: Bool) -> DialVector {
        guard values.indices.contains(axis) else { return self }
        var next = values
        let oldValue = next[axis]
        guard linked else {
            next[axis] = newValue
            return DialVector(next)
        }
        if oldValue == 0 {
            let delta = newValue - oldValue
            for index in values.indices where index != axis {
                next[index] = values[index] + delta
            }
        } else {
            let ratio = newValue / oldValue
            for index in values.indices where index != axis {
                next[index] = values[index] * ratio
            }
        }
        next[axis] = newValue
        return DialVector(next)
    }
}

public enum DialAngleMath {
    /// Wrap degrees into 0..<360 and snap to a step when one is configured.
    public static func normalize(_ degrees: Double, step: Double) -> Double {
        guard degrees.isFinite else { return 0 }
        var value = degrees.truncatingRemainder(dividingBy: 360)
        if value < 0 { value += 360 }
        if step > 0 {
            let steps = (value / step).rounded()
            value = steps * step
            if value >= 360 { value = 0 }
            if value < 0 { value += 360 }
        }
        // Avoid -0 or floating point noise like 29.999999999999996.
        return abs(value) < 1e-9 ? 0 : value
    }
}

func dialClampStep(_ value: Double, step: Double, in range: ClosedRange<Double>) -> Double {
    dialRound(value, step: step, within: range)
}

func dialNormalizedRange(_ value: DialRange, bounds: ClosedRange<Double>, step: Double) -> DialRange {
    let start = dialClampStep(value.start, step: step, in: bounds)
    let end = dialClampStep(value.end, step: step, in: bounds)
    return DialRange(min(start, end), max(start, end))
}

func dialNormalizedStepper(_ value: Int, lower: Int, upper: Int, step: Int) -> Int {
    let step = max(1, step)
    let clamped = min(max(value, lower), upper)
    let offset = clamped - lower
    let aligned = lower + ((offset + step / 2) / step) * step
    return min(max(aligned, lower), upper)
}

func dialNormalizedVector(_ value: DialVector, axes: [DialVectorAxisSpec], linked: Bool?) -> DialVector {
    var values = value.values
    for index in values.indices {
        let spec = axes[min(index, axes.count - 1)]
        values[index] = dialClampStep(values[index], step: spec.step, in: spec.lowerBound...spec.upperBound)
    }
    return DialVector(values)
}

package struct DialVectorAxisSpec: Equatable {
    package let label: String
    package let lowerBound: Double
    package let upperBound: Double
    package let step: Double
    package let unit: String?

    package static func specs(count: Int, labels: [String]?, min: [Double]?, max: [Double]?, step: [Double]?, unit: [String?]?) -> [DialVectorAxisSpec] {
        let defaultLabels = ["X", "Y", "Z", "W"]
        return (0..<count).map { index in
            let lower = min.flatMap { $0.indices.contains(index) ? $0[index] : $0.last } ?? -1_000_000
            let upper = max.flatMap { $0.indices.contains(index) ? $0[index] : $0.last } ?? 1_000_000
            let axisStep = step.flatMap { $0.indices.contains(index) ? $0[index] : $0.last } ?? 0.01
            let label = labels.flatMap { $0.indices.contains(index) ? $0[index] : nil }
                ?? defaultLabels[Swift.min(index, defaultLabels.count - 1)]
            let axisUnit = unit.flatMap { $0.indices.contains(index) ? $0[index] : nil }
            return DialVectorAxisSpec(
                label: label,
                lowerBound: Swift.min(lower, upper),
                upperBound: Swift.max(lower, upper),
                step: Swift.max(0, axisStep),
                unit: axisUnit
            )
        }
    }
}

func dialRandomDouble(in range: ClosedRange<Double>, step: Double) -> Double {
    guard range.upperBound > range.lowerBound else { return range.lowerBound }
    guard step > 0 else { return Double.random(in: range) }
    let stepCount = max(0, Int(((range.upperBound - range.lowerBound) / step).rounded()))
    let index = Int.random(in: 0...stepCount)
    return min(range.upperBound, range.lowerBound + Double(index) * step)
}

func dialRandomInt(lower: Int, upper: Int, step: Int = 1) -> Int {
    guard upper > lower else { return lower }
    let step = max(1, step)
    let stepCount = max(0, (upper - lower) / step)
    let index = Int.random(in: 0...stepCount)
    return min(upper, lower + index * step)
}
