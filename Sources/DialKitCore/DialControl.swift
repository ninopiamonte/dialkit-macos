import Foundation
import DialkitmacOSProtocol

package struct DialResolvedControl: Identifiable {
    package let path: String
    package let label: String
    package let kind: DialResolvedControlKind

    package init(path: String, label: String, kind: DialResolvedControlKind) {
        self.path = path
        self.label = label
        self.kind = kind
    }

    package var id: String {
        switch kind {
        case let .group(group):
            return "\(path)|group|\(group.collapsed)"
        default:
            return path
        }
    }
}

package indirect enum DialResolvedControlKind {
    case slider(DialResolvedSlider)
    case toggle(DialResolvedToggle)
    case text(DialResolvedText)
    case color(DialResolvedColor)
    case select(DialResolvedSelect)
    case spring(DialResolvedSpring)
    case transition(DialResolvedTransition)
    case group(DialResolvedGroup)
    case action(DialResolvedAction)
    case range(DialResolvedRange)
    case angle(DialResolvedAngle)
    case vector(DialResolvedVector)
    case stepper(DialResolvedStepper)
    case seed(DialResolvedSeed)
    case progress(DialResolvedProgress)
    case monitor(DialResolvedMonitor)
}

package struct DialResolvedRange {
    package let lowerBound: Double
    package let upperBound: Double
    package let step: Double
    package let unit: String?
    package let get: () -> DialRange
    package let set: (DialRange) -> Void

    package init(lowerBound: Double, upperBound: Double, step: Double, unit: String?, get: @escaping () -> DialRange, set: @escaping (DialRange) -> Void) {
        self.lowerBound = lowerBound
        self.upperBound = upperBound
        self.step = step
        self.unit = unit
        self.get = get
        self.set = set
    }
}

package struct DialResolvedAngle {
    package let step: Double
    package let unit: String?
    package let get: () -> Double
    package let set: (Double) -> Void

    package init(step: Double, unit: String?, get: @escaping () -> Double, set: @escaping (Double) -> Void) {
        self.step = step
        self.unit = unit
        self.get = get
        self.set = set
    }
}

package extension DialVectorAxisSpec {
    var snapshot: DialKitVectorAxisSnapshot {
        DialKitVectorAxisSnapshot(label: label, lowerBound: lowerBound, upperBound: upperBound, step: step, unit: unit)
    }
}

package struct DialResolvedVector {
    package let axes: [DialVectorAxisSpec]
    package let linked: Bool?
    package let get: () -> DialVector
    package let set: (DialVector) -> Void

    package init(axes: [DialVectorAxisSpec], linked: Bool?, get: @escaping () -> DialVector, set: @escaping (DialVector) -> Void) {
        self.axes = axes
        self.linked = linked
        self.get = get
        self.set = set
    }
}

package struct DialResolvedStepper {
    package let lowerBound: Int
    package let upperBound: Int
    package let step: Int
    package let get: () -> Int
    package let set: (Int) -> Void

    package init(lowerBound: Int, upperBound: Int, step: Int, get: @escaping () -> Int, set: @escaping (Int) -> Void) {
        self.lowerBound = lowerBound
        self.upperBound = upperBound
        self.step = step
        self.get = get
        self.set = set
    }
}

package struct DialResolvedSeed {
    package let lowerBound: Int
    package let upperBound: Int
    package let get: () -> Int
    package let set: (Int) -> Void

    package init(lowerBound: Int, upperBound: Int, get: @escaping () -> Int, set: @escaping (Int) -> Void) {
        self.lowerBound = lowerBound
        self.upperBound = upperBound
        self.get = get
        self.set = set
    }
}

package struct DialResolvedProgress {
    package let duration: Double
    package let loops: Bool
    package let get: () -> Double
    package let set: (Double) -> Void

    package init(duration: Double, loops: Bool, get: @escaping () -> Double, set: @escaping (Double) -> Void) {
        self.duration = duration
        self.loops = loops
        self.get = get
        self.set = set
    }
}

package struct DialResolvedMonitor {
    package let lowerBound: Double?
    package let upperBound: Double?
    package let interval: Double
    package let decimals: Int
    package let unit: String?
    package let get: () -> Double

    package init(lowerBound: Double?, upperBound: Double?, interval: Double, decimals: Int, unit: String?, get: @escaping () -> Double) {
        self.lowerBound = lowerBound
        self.upperBound = upperBound
        self.interval = interval
        self.decimals = decimals
        self.unit = unit
        self.get = get
    }
}

package struct DialResolvedSlider {
    package let range: ClosedRange<Double>
    package let step: Double
    package let unit: String?
    package let numericType: DialKitSliderValueType
    package let get: () -> Double
    package let set: (Double) -> Void

    package init(range: ClosedRange<Double>, step: Double, unit: String?, numericType: DialKitSliderValueType = .double, get: @escaping () -> Double, set: @escaping (Double) -> Void) {
        self.range = range
        self.step = step
        self.unit = unit
        self.numericType = numericType
        self.get = get
        self.set = set
    }
}

package struct DialResolvedToggle {
    package let get: () -> Bool
    package let set: (Bool) -> Void

    package init(get: @escaping () -> Bool, set: @escaping (Bool) -> Void) {
        self.get = get
        self.set = set
    }
}

package struct DialResolvedText {
    package let placeholder: String?
    package let get: () -> String
    package let set: (String) -> Void

    package init(placeholder: String?, get: @escaping () -> String, set: @escaping (String) -> Void) {
        self.placeholder = placeholder
        self.get = get
        self.set = set
    }
}

package struct DialResolvedColor {
    package let get: () -> String
    package let set: (String) -> Void

    package init(get: @escaping () -> String, set: @escaping (String) -> Void) {
        self.get = get
        self.set = set
    }
}

package struct DialResolvedSelect {
    package let options: [DialOption]
    package let get: () -> String
    package let set: (String) -> Void

    package init(options: [DialOption], get: @escaping () -> String, set: @escaping (String) -> Void) {
        self.options = options
        self.get = get
        self.set = set
    }
}

package struct DialResolvedSpring {
    package let get: () -> DialSpring
    package let set: (DialSpring) -> Void

    package init(get: @escaping () -> DialSpring, set: @escaping (DialSpring) -> Void) {
        self.get = get
        self.set = set
    }
}

package struct DialResolvedTransition {
    package let get: () -> DialTransition
    package let set: (DialTransition) -> Void

    package init(get: @escaping () -> DialTransition, set: @escaping (DialTransition) -> Void) {
        self.get = get
        self.set = set
    }
}

package struct DialResolvedGroup {
    package let collapsed: Bool
    package let children: [DialResolvedControl]

    package init(collapsed: Bool, children: [DialResolvedControl]) {
        self.collapsed = collapsed
        self.children = children
    }
}

package struct DialResolvedAction {
    package let trigger: () -> Void

    package init(trigger: @escaping () -> Void) {
        self.trigger = trigger
    }
}

package indirect enum DialControlNode<Model> {
    case slider(
        path: String,
        label: String,
        range: ClosedRange<Double>,
        step: Double,
        unit: String?,
        numericType: DialKitSliderValueType,
        getter: (Model) -> Double,
        setter: (inout Model, Double) -> Void
    )
    case toggle(
        path: String,
        label: String,
        getter: (Model) -> Bool,
        setter: (inout Model, Bool) -> Void
    )
    case text(
        path: String,
        label: String,
        placeholder: String?,
        getter: (Model) -> String,
        setter: (inout Model, String) -> Void
    )
    case color(
        path: String,
        label: String,
        getter: (Model) -> String,
        setter: (inout Model, String) -> Void
    )
    case select(
        path: String,
        label: String,
        options: [DialOption],
        getter: (Model) -> String,
        setter: (inout Model, String) -> Void
    )
    case spring(
        path: String,
        label: String,
        getter: (Model) -> DialSpring,
        setter: (inout Model, DialSpring) -> Void
    )
    case transition(
        path: String,
        label: String,
        getter: (Model) -> DialTransition,
        setter: (inout Model, DialTransition) -> Void
    )
    case group(
        path: String,
        label: String,
        collapsed: Bool,
        children: [DialControlNode<Model>]
    )
    case action(
        path: String,
        label: String
    )
    case range(
        path: String,
        label: String,
        lowerBound: Double,
        upperBound: Double,
        step: Double,
        unit: String?,
        getter: (Model) -> DialRange,
        setter: (inout Model, DialRange) -> Void
    )
    case angle(
        path: String,
        label: String,
        step: Double,
        unit: String?,
        getter: (Model) -> Double,
        setter: (inout Model, Double) -> Void
    )
    case vector(
        path: String,
        label: String,
        labels: [String]?,
        min: [Double]?,
        max: [Double]?,
        step: [Double]?,
        unit: [String?]?,
        linked: Bool?,
        getter: (Model) -> DialVector,
        setter: (inout Model, DialVector) -> Void
    )
    case stepper(
        path: String,
        label: String,
        lowerBound: Int,
        upperBound: Int,
        step: Int,
        getter: (Model) -> Int,
        setter: (inout Model, Int) -> Void
    )
    case seed(
        path: String,
        label: String,
        lowerBound: Int,
        upperBound: Int,
        getter: (Model) -> Int,
        setter: (inout Model, Int) -> Void
    )
    case progress(
        path: String,
        label: String,
        duration: Double,
        loops: Bool,
        getter: (Model) -> Double,
        setter: (inout Model, Double) -> Void
    )
    case monitor(
        path: String,
        label: String,
        lowerBound: Double?,
        upperBound: Double?,
        interval: Double,
        decimals: Int,
        unit: String?,
        read: (Model) -> Double
    )
}

public struct DialControl<Model> {
    package let node: DialControlNode<Model>

    fileprivate init(node: DialControlNode<Model>) {
        self.node = node
    }

    public static func slider<Value: DialNumericValue>(
        _ path: String,
        keyPath: WritableKeyPath<Model, Value>,
        label: String? = nil,
        range: ClosedRange<Value>,
        step: Value? = nil,
        unit: String? = nil
    ) -> DialControl<Model> {
        // Preserve Float's intended decimal precision when describing a stepped
        // control. Promoting its binary representation to Double adds digits
        // that were never present in the model's value or step.
        func decimalValue(_ value: Value) -> Double {
            if let float = value as? Float, let decimal = Double(String(float)) { return decimal }
            return value.dialDoubleValue
        }
        let doubleRange = decimalValue(range.lowerBound)...decimalValue(range.upperBound)
        var doubleStep = step.map(decimalValue) ?? dialInferredStep(for: doubleRange)
        if Value.self == Int.self {
            // Integer models cannot acknowledge fractional slider values.
            doubleStep = max(1, doubleStep)
        }
        return DialControl<Model>(
            node: .slider(
                path: path,
                label: label ?? dialFormattedLabel(path),
                range: doubleRange,
                step: doubleStep,
                unit: unit,
                numericType: Value.self == Float.self ? .float : .double,
                getter: { model in
                    doubleStep > 0 ? decimalValue(model[keyPath: keyPath]) : model[keyPath: keyPath].dialDoubleValue
                },
                setter: { model, newValue in
                    let currentValue = model[keyPath: keyPath]
                    // Preserve an in-range integer that already has this wire
                    // value; adjacent large integers can share one Double.
                    if range.contains(currentValue), currentValue.dialDoubleValue == newValue { return }
                    let converted = Value(dialDoubleValue: newValue)
                    // Large Int bounds can map to the same Double. Enforce the
                    // original typed bounds after conversion as well.
                    model[keyPath: keyPath] = min(max(converted, range.lowerBound), range.upperBound)
                }
            )
        )
    }

    public static func toggle(
        _ path: String,
        keyPath: WritableKeyPath<Model, Bool>,
        label: String? = nil
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .toggle(
                path: path,
                label: label ?? dialFormattedLabel(path),
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in model[keyPath: keyPath] = newValue }
            )
        )
    }

    public static func text(
        _ path: String,
        keyPath: WritableKeyPath<Model, String>,
        label: String? = nil,
        placeholder: String? = nil
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .text(
                path: path,
                label: label ?? dialFormattedLabel(path),
                placeholder: placeholder,
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in model[keyPath: keyPath] = newValue }
            )
        )
    }

    public static func color(
        _ path: String,
        keyPath: WritableKeyPath<Model, String>,
        label: String? = nil
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .color(
                path: path,
                label: label ?? dialFormattedLabel(path),
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in model[keyPath: keyPath] = newValue }
            )
        )
    }

    public static func select(
        _ path: String,
        keyPath: WritableKeyPath<Model, String>,
        label: String? = nil,
        options: [DialOption]
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .select(
                path: path,
                label: label ?? dialFormattedLabel(path),
                options: options,
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in model[keyPath: keyPath] = newValue }
            )
        )
    }

    public static func select(
        _ path: String,
        keyPath: WritableKeyPath<Model, String>,
        label: String? = nil,
        options: [String]
    ) -> DialControl<Model> {
        select(path, keyPath: keyPath, label: label, options: options.map { DialOption($0) })
    }

    public static func spring(
        _ path: String,
        keyPath: WritableKeyPath<Model, DialSpring>,
        label: String? = nil
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .spring(
                path: path,
                label: label ?? dialFormattedLabel(path),
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in model[keyPath: keyPath] = newValue }
            )
        )
    }

    public static func transition(
        _ path: String,
        keyPath: WritableKeyPath<Model, DialTransition>,
        label: String? = nil
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .transition(
                path: path,
                label: label ?? dialFormattedLabel(path),
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in model[keyPath: keyPath] = newValue }
            )
        )
    }

    public static func group(
        _ path: String,
        label: String? = nil,
        collapsed: Bool = false,
        children: [DialControl<Model>]
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .group(
                path: path,
                label: label ?? dialFormattedLabel(path),
                collapsed: collapsed,
                children: children.map(\.node)
            )
        )
    }

    public static func action(
        _ path: String,
        label: String? = nil
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .action(
                path: path,
                label: label ?? dialFormattedLabel(path)
            )
        )
    }

    /// A sorted `DialRange` pair tuned between `bounds`. Drag either endpoint.
    public static func range(
        _ path: String,
        keyPath: WritableKeyPath<Model, DialRange>,
        label: String? = nil,
        bounds: ClosedRange<Double> = 0...100,
        step: Double? = nil,
        unit: String? = nil
    ) -> DialControl<Model> {
        let resolvedStep = step ?? ((bounds.upperBound - bounds.lowerBound) <= 1 ? 0.01 : 1)
        return DialControl<Model>(
            node: .range(
                path: path,
                label: label ?? dialFormattedLabel(path),
                lowerBound: bounds.lowerBound,
                upperBound: bounds.upperBound,
                step: resolvedStep,
                unit: unit,
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in
                    model[keyPath: keyPath] = dialNormalizedRange(newValue, bounds: bounds, step: resolvedStep)
                }
            )
        )
    }

    /// Degrees from 0 up to 360, wrapping in either direction.
    public static func angle<Value: DialNumericValue>(
        _ path: String,
        keyPath: WritableKeyPath<Model, Value>,
        label: String? = nil,
        step: Double = 1,
        unit: String? = "°"
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .angle(
                path: path,
                label: label ?? dialFormattedLabel(path),
                step: step,
                unit: unit,
                getter: { model in
                    let value = model[keyPath: keyPath].dialDoubleValue
                    return Value.self == Float.self
                        ? Double(String(Float(value))) ?? value
                        : value
                },
                setter: { model, newValue in
                    let normalized = DialAngleMath.normalize(newValue, step: step)
                    model[keyPath: keyPath] = Value(dialDoubleValue: normalized)
                }
            )
        )
    }

    /// A 2–4 axis numeric tuple. Set `linked` to show a link toggle
    /// (`true` starts linked, `false` independent, `nil` hides it).
    public static func vector(
        _ path: String,
        keyPath: WritableKeyPath<Model, DialVector>,
        label: String? = nil,
        labels: [String]? = nil,
        min: [Double]? = nil,
        max: [Double]? = nil,
        step: [Double]? = nil,
        unit: [String?]? = nil,
        linked: Bool? = nil
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .vector(
                path: path,
                label: label ?? dialFormattedLabel(path),
                labels: labels,
                min: min,
                max: max,
                step: step,
                unit: unit,
                linked: linked,
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in
                    let count = newValue.count
                    let axes = DialVectorAxisSpec.specs(count: count, labels: labels, min: min, max: max, step: step, unit: unit)
                    model[keyPath: keyPath] = dialNormalizedVector(newValue, axes: axes, linked: linked)
                }
            )
        )
    }

    /// An integer stepped control, such as a count between 1 and 12.
    public static func stepper(
        _ path: String,
        keyPath: WritableKeyPath<Model, Int>,
        label: String? = nil,
        range: ClosedRange<Int> = 0...10,
        step: Int = 1
    ) -> DialControl<Model> {
        let resolvedStep = max(1, step)
        return DialControl<Model>(
            node: .stepper(
                path: path,
                label: label ?? dialFormattedLabel(path),
                lowerBound: range.lowerBound,
                upperBound: range.upperBound,
                step: resolvedStep,
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in
                    model[keyPath: keyPath] = dialNormalizedStepper(newValue, lower: range.lowerBound, upper: range.upperBound, step: resolvedStep)
                }
            )
        )
    }

    /// An integer seed that can be rolled / randomized inside its range.
    public static func seed(
        _ path: String,
        keyPath: WritableKeyPath<Model, Int>,
        label: String? = nil,
        range: ClosedRange<Int> = 0...999_999
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .seed(
                path: path,
                label: label ?? dialFormattedLabel(path),
                lowerBound: range.lowerBound,
                upperBound: range.upperBound,
                getter: { $0[keyPath: keyPath] },
                setter: { model, newValue in
                    model[keyPath: keyPath] = min(max(newValue, range.lowerBound), range.upperBound)
                }
            )
        )
    }

    /// A 0–1 travel value with play/pause and optional looping.
    public static func progress<Value: DialNumericValue>(
        _ path: String,
        keyPath: WritableKeyPath<Model, Value>,
        label: String? = nil,
        duration: Double = 1,
        loop: Bool = false
    ) -> DialControl<Model> {
        let resolvedDuration = duration.isFinite && duration > 0 ? duration : 1
        return DialControl<Model>(
            node: .progress(
                path: path,
                label: label ?? dialFormattedLabel(path),
                duration: resolvedDuration,
                loops: loop,
                getter: { model in
                    let value = model[keyPath: keyPath].dialDoubleValue
                    return Value.self == Float.self
                        ? Double(String(Float(value))) ?? value
                        : value
                },
                setter: { model, newValue in
                    let clamped = min(max(newValue.isFinite ? newValue : 0, 0), 1)
                    model[keyPath: keyPath] = Value(dialDoubleValue: dialRound(clamped, step: 0.01, within: 0...1))
                }
            )
        )
    }

    /// A read-only sampled value shown as a graph; it never enters values,
    /// presets, or saved defaults.
    public static func monitor(
        _ path: String,
        label: String? = nil,
        min: Double? = nil,
        max: Double? = nil,
        interval: Double = 0.05,
        decimals: Int = 2,
        unit: String? = nil,
        read: @escaping (Model) -> Double
    ) -> DialControl<Model> {
        DialControl<Model>(
            node: .monitor(
                path: path,
                label: label ?? dialFormattedLabel(path),
                lowerBound: min,
                upperBound: max,
                interval: Swift.max(0.016, interval.isFinite ? interval : 0.05),
                decimals: Swift.max(0, decimals),
                unit: unit,
                read: read
            )
        )
    }
}

package extension DialControlNode where Model: Codable & Equatable {
    /// Whether a resolved control path is selected by `paths` (nil/empty means
    /// all) and not blocked by an excluded path such as a locked control.
    static func includes(path: String, paths: Set<String>?, excluding: Set<String>) -> Bool {
        if excluding.contains(where: { path == $0 || path.hasPrefix($0 + ".") }) {
            return false
        }
        guard let paths, !paths.isEmpty else { return true }
        return paths.contains(where: { path == $0 || path.hasPrefix($0 + ".") })
    }

    func reset(current: inout Model, defaults: Model, paths: Set<String>?, excluding: Set<String>, prefix: String = "") {
        switch self {
        case let .slider(path, _, _, _, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .toggle(path, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .text(path, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .color(path, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .select(path, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .spring(path, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .transition(path, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .range(path, _, _, _, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .angle(path, _, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .vector(path, _, _, _, _, _, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .stepper(path, _, _, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .seed(path, _, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .progress(path, _, _, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, getter(defaults))
        case let .group(path, _, _, children):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            for child in children {
                child.reset(current: &current, defaults: defaults, paths: paths, excluding: excluding, prefix: resolved)
            }
        case .action, .monitor:
            break
        }
    }

    func randomize(current: inout Model, paths: Set<String>?, excluding: Set<String>, prefix: String = "") {
        switch self {
        case let .slider(path, _, range, step, _, _, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, dialRandomDouble(in: range, step: step))
        case let .toggle(path, _, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, Bool.random())
        case let .color(path, _, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            let value = UInt32.random(in: 0...0xFF_FFFF)
            setter(&current, String(format: "#%06X", value))
        case let .select(path, _, options, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding),
                  let choice = options.randomElement() else { return }
            setter(&current, choice.value)
        case let .range(path, _, lower, upper, step, _, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            let a = dialRandomDouble(in: lower...upper, step: step)
            let b = dialRandomDouble(in: lower...upper, step: step)
            setter(&current, DialRange(min(a, b), max(a, b)))
        case let .angle(path, _, step, _, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            let raw = dialRandomDouble(in: 0...360, step: step)
            setter(&current, DialAngleMath.normalize(raw, step: step))
        case let .vector(path, _, labels, min, max, step, unit, _, getter, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            let count = getter(current).count
            let axes = DialVectorAxisSpec.specs(count: count, labels: labels, min: min, max: max, step: step, unit: unit)
            let values = axes.map { axis in
                dialRandomDouble(in: axis.lowerBound...axis.upperBound, step: axis.step)
            }
            setter(&current, DialVector(values))
        case let .stepper(path, _, lower, upper, step, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, dialRandomInt(lower: lower, upper: upper, step: step))
        case let .seed(path, _, lower, upper, _, setter):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            guard Self.includes(path: resolved, paths: paths, excluding: excluding) else { return }
            setter(&current, Int.random(in: lower...upper))
        case let .group(path, _, _, children):
            let resolved = dialResolvedPath(prefix: prefix, path: path)
            for child in children {
                child.randomize(current: &current, paths: paths, excluding: excluding, prefix: resolved)
            }
        case .text, .spring, .transition, .progress, .monitor, .action:
            break
        }
    }
}

package extension DialControlNode where Model: Codable & Equatable {
    func normalize(current: inout Model, fallback: Model) {
        switch self {
        case let .slider(_, _, range, step, _, _, getter, setter):
            let currentValue = getter(current)
            setter(&current, dialRound(currentValue, step: step, within: range))
        case .toggle:
            break
        case .text:
            break
        case let .color(_, _, getter, setter):
            let currentValue = getter(current)
            guard !currentValue.isEmpty, dialIsValidColorValue(currentValue) else {
                setter(&current, getter(fallback))
                return
            }
        case let .select(_, _, options, getter, setter):
            let currentValue = getter(current)
            let valid = Set(options.map(\.value))
            guard valid.contains(currentValue) else {
                let fallbackValue = getter(fallback)
                if valid.contains(fallbackValue) {
                    setter(&current, fallbackValue)
                } else if let first = options.first {
                    setter(&current, first.value)
                }
                return
            }
        case .spring, .transition:
            normalizeMotion(current: &current, fallback: fallback)
        case let .group(_, _, _, children):
            for child in children {
                child.normalize(current: &current, fallback: fallback)
            }
        case .action:
            break
        case let .range(_, _, lower, upper, step, _, getter, setter):
            let bounds = lower...upper
            let value = getter(current)
            if !value.start.isFinite || !value.end.isFinite {
                setter(&current, getter(fallback))
            } else {
                setter(&current, dialNormalizedRange(value, bounds: bounds, step: step))
            }
        case let .angle(_, _, step, _, getter, setter):
            let value = getter(current)
            guard value.isFinite else {
                setter(&current, getter(fallback))
                return
            }
            setter(&current, DialAngleMath.normalize(value, step: step))
        case let .vector(_, _, labels, min, max, step, unit, linked, getter, setter):
            let raw = getter(current)
            let axes = DialVectorAxisSpec.specs(count: raw.count, labels: labels, min: min, max: max, step: step, unit: unit)
            setter(&current, dialNormalizedVector(raw, axes: axes, linked: linked))
        case let .stepper(_, _, lower, upper, step, getter, setter):
            setter(&current, dialNormalizedStepper(getter(current), lower: lower, upper: upper, step: step))
        case let .seed(_, _, lower, upper, getter, setter):
            setter(&current, min(max(getter(current), lower), upper))
        case let .progress(_, _, _, _, getter, setter):
            let value = getter(current)
            let clamped = min(max(value.isFinite ? value : 0, 0), 1)
            setter(&current, dialRound(clamped, step: 0.01, within: 0...1))
        case .monitor:
            break
        }
    }

    /// Keep local rendering, presets, and remote snapshots on the same valid
    /// motion value. A malformed initial value falls back to the public default.
    func normalizeMotion(current: inout Model, fallback: Model) {
        switch self {
        case let .spring(_, _, getter, setter):
            guard !DialKitSpringValue(getter(current)).isValid else { return }
            let previous = getter(fallback)
            setter(&current, DialKitSpringValue(previous).isValid ? previous : .default)
        case let .transition(_, _, getter, setter):
            guard !DialKitTransitionValue(getter(current)).isValid else { return }
            let previous = getter(fallback)
            setter(&current, DialKitTransitionValue(previous).isValid ? previous : .default)
        case let .group(_, _, _, children):
            for child in children { child.normalizeMotion(current: &current, fallback: fallback) }
        default: break
        }
    }

    func resolve(state: DialPanelState<Model>, prefix: String = "") -> [DialResolvedControl] {
        switch self {
        case let .slider(path, label, range, step, unit, numericType, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .slider(
                        DialResolvedSlider(
                            range: range,
                            step: step,
                            unit: unit,
                            numericType: numericType,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, dialRound(newValue, step: step, within: range))
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .toggle(path, label, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .toggle(
                        DialResolvedToggle(
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, newValue)
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .text(path, label, placeholder, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .text(
                        DialResolvedText(
                            placeholder: placeholder,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, newValue)
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .color(path, label, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .color(
                        DialResolvedColor(
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, newValue)
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .select(path, label, options, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .select(
                        DialResolvedSelect(
                            options: options,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, newValue)
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .spring(path, label, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .spring(
                        DialResolvedSpring(
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, newValue)
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .transition(path, label, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .transition(
                        DialResolvedTransition(
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, newValue)
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .group(path, label, collapsed, children):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .group(
                        DialResolvedGroup(
                            collapsed: collapsed,
                            children: children.flatMap { $0.resolve(state: state, prefix: resolvedPath) }
                        )
                    )
                )
            ]
        case let .action(path, label):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .action(
                        DialResolvedAction(
                            trigger: {
                                state.triggerAction(path: resolvedPath)
                            }
                        )
                    )
                )
            ]
        case let .range(path, label, lower, upper, step, unit, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            let bounds = lower...upper
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .range(
                        DialResolvedRange(
                            lowerBound: lower,
                            upperBound: upper,
                            step: step,
                            unit: unit,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, dialNormalizedRange(newValue, bounds: bounds, step: step))
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .angle(path, label, step, unit, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .angle(
                        DialResolvedAngle(
                            step: step,
                            unit: unit,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, DialAngleMath.normalize(newValue, step: step))
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .vector(path, label, labels, min, max, step, unit, linked, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            let currentCount = getter(state.values).count
            let axes = DialVectorAxisSpec.specs(count: currentCount, labels: labels, min: min, max: max, step: step, unit: unit)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .vector(
                        DialResolvedVector(
                            axes: axes,
                            linked: linked,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, dialNormalizedVector(newValue, axes: axes, linked: linked))
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .stepper(path, label, lower, upper, step, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .stepper(
                        DialResolvedStepper(
                            lowerBound: lower,
                            upperBound: upper,
                            step: step,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, dialNormalizedStepper(newValue, lower: lower, upper: upper, step: step))
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .seed(path, label, lower, upper, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .seed(
                        DialResolvedSeed(
                            lowerBound: lower,
                            upperBound: upper,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                setter(&updated, min(max(newValue, lower), upper))
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .progress(path, label, duration, loops, getter, setter):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .progress(
                        DialResolvedProgress(
                            duration: duration,
                            loops: loops,
                            get: { getter(state.values) },
                            set: { newValue in
                                var updated = dialCopyModel(state.values)
                                let clamped = min(max(newValue.isFinite ? newValue : 0, 0), 1)
                                setter(&updated, dialRound(clamped, step: 0.01, within: 0...1))
                                state.values = updated
                            }
                        )
                    )
                )
            ]
        case let .monitor(path, label, lower, upper, interval, decimals, unit, read):
            let resolvedPath = dialResolvedPath(prefix: prefix, path: path)
            return [
                DialResolvedControl(
                    path: resolvedPath,
                    label: label,
                    kind: .monitor(
                        DialResolvedMonitor(
                            lowerBound: lower,
                            upperBound: upper,
                            interval: interval,
                            decimals: decimals,
                            unit: unit,
                            get: { read(state.values) }
                        )
                    )
                )
            ]
        }
    }
}
