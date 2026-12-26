import SwiftUI
import CoreGraphics
import DialkitmacOSCore

public enum DialColorPickerStyle {
    case panel
    case embedded
}

public enum DialColorPickerPresentation {
    case popover
    case inline
}

/// A full DialKit v3 color and gradient editor. The compact row shows a hex /
/// CSS field and swatch; clicking the swatch opens the full picker with solid
/// and gradient modes, stop editing, OKLCH / Display P3 output, hue and opacity.
public struct DialColorControl: View {
    let label: String
    @Binding var value: String
    var allowGradient: Bool = true
    var style: DialColorPickerStyle = .panel
    var presentation: DialColorPickerPresentation = .popover

    @State private var isPresented = false
    @State private var draft = ""
    @State private var isValid = true
    @FocusState private var fieldFocused: Bool

    public init(
        label: String,
        value: Binding<String>,
        allowGradient: Bool = true,
        style: DialColorPickerStyle = .panel,
        presentation: DialColorPickerPresentation = .popover
    ) {
        self.label = label
        self._value = value
        self.allowGradient = allowGradient
        self.style = style
        self.presentation = presentation
    }

    private var gradient: DialGradient? {
        allowGradient ? DialGradient.parse(value) : nil
    }

    private var hasGradient: Bool { gradient != nil }

    private var swatchWidth: CGFloat {
        if style == .embedded { return hasGradient ? 34 : 26 }
        return hasGradient ? 92 : 24
    }

    public var body: some View {
        Group {
            switch presentation {
            case .popover:
                rowContent
                    .popover(isPresented: $isPresented, arrowEdge: .trailing) {
                        pickerPanel
                            .frame(width: 300)
                    }
            case .inline:
                VStack(alignment: .leading, spacing: 8) {
                    rowContent
                    pickerPanel
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .onAppear {
            draft = value
            validateDraft()
        }
    }

    private var pickerPanel: some View {
        DialColorPickerPanel(
            value: $value,
            allowGradient: allowGradient
        )
    }

    private var rowContent: some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: style == .embedded ? 11.5 : 13, weight: .medium))
                .foregroundStyle(style == .embedded ? Color.primary : Color.white.opacity(0.7))
                .lineLimit(1)

            Spacer(minLength: 6)

            TextField("#FFFFFF", text: $draft)
                .textFieldStyle(.plain)
                .font(.system(size: style == .embedded ? 10.5 : 13, weight: .medium, design: .monospaced))
                .foregroundStyle(style == .embedded ? Color.primary : Color.white.opacity(0.7))
                .multilineTextAlignment(.trailing)
                .padding(.horizontal, style == .embedded ? 6 : 0)
                .frame(width: style == .embedded ? 96 : 104, height: style == .embedded ? 24 : 28)
                .background {
                    if style == .embedded {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    }
                }
                .overlay {
                    if style == .embedded {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(isValid ? Color.primary.opacity(0.10) : Color.red.opacity(0.75), lineWidth: 1)
                    }
                }
                .overlay {
                    if style == .panel {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(isValid ? Color.clear : Color.red.opacity(0.75), lineWidth: 1)
                    }
                }
                .focused($fieldFocused)
                .onSubmit { commitField() }
                .onChange(of: draft) { _, _ in validateDraft() }
                .onChange(of: fieldFocused) { _, focused in
                    if !focused { commitField() }
                }
                .onChange(of: value) { _, newValue in
                    if !fieldFocused, draft != newValue {
                        draft = newValue
                        isValid = true
                    }
                }
                .accessibilityLabel("\(label) color value")

            if presentation == .popover {
                Button {
                    isPresented.toggle()
                } label: {
                    swatchButtonLabel
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Pick \(label.lowercased()) color")
            } else {
                swatchButtonLabel
                    .accessibilityLabel("Pick \(label.lowercased()) color")
            }
        }
        .frame(height: style == .embedded ? 30 : 36)
        .padding(.horizontal, style == .embedded ? 8 : 12)
        .background {
            if style == .panel {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(0.05))
            }
        }
    }

    private var swatchButtonLabel: some View {
        swatch
            .frame(width: swatchWidth, height: 24)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1)
            }
    }

    @ViewBuilder
    private var swatch: some View {
        if let gradient {
            DialGradientFill(gradient: gradient)
        } else {
            Color(dialCSS: value)
        }
    }

    private func validateDraft() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let validGradient = allowGradient && DialGradient.parse(trimmed) != nil
        isValid = trimmed.isEmpty || DialColorMath.parseColor(trimmed) != nil || validGradient
    }

    private func commitField() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let gradientValue = allowGradient ? DialGradient.parse(trimmed) : nil
        if gradientValue != nil || DialColorMath.parseColor(trimmed) != nil {
            if value != trimmed { value = trimmed }
            isValid = true
        } else if trimmed.isEmpty {
            draft = value
            isValid = true
        } else {
            draft = value
            isValid = true
        }
    }
}

/// Inline full picker panel. Use `DialColorControl` for a row + popover, or
/// embed this view directly.
public struct DialColorPickerPanel: View {
    @Binding var value: String
    var allowGradient: Bool

    @State private var gradient: DialGradient?
    @State private var selectedStop = 0
    @State private var color = DialColor(l: 0.7, c: 0.15, h: 240, a: 1)
    @State private var format: DialColorFormat = .hex
    @State private var saturation: Double = 0.7
    @State private var previousGradient: DialGradient?
    @State private var outputDraft = ""
    @State private var outputInvalid = false
    @FocusState private var outputFocused: Bool
    @State private var lastPublished: String?

    public init(value: Binding<String>, allowGradient: Bool = true) {
        self._value = value
        self.allowGradient = allowGradient
    }

    private var currentColorText: String {
        if let gradient, gradient.stops.indices.contains(selectedStop) {
            return gradient.stops[selectedStop].color
        }
        return value
    }

    private var planeSpace: DialColorSpace {
        (format == .p3 || format == .oklch) ? .p3 : .srgb
    }

    private var selectedFillMode: String {
        gradient?.kind.rawValue ?? "solid"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if allowGradient {
                DialColorSegmented(
                    options: [("solid", "Solid"), ("linear", "Linear"), ("radial", "Radial"), ("conic", "Angular")],
                    selection: selectedFillMode,
                    onSelect: switchMode
                )
            }

            if let gradient {
                DialGradientTrackEditor(gradient: Binding(
                    get: { self.gradient ?? gradient },
                    set: { newValue in
                        self.gradient = newValue
                        publishGradient()
                    }
                ), selected: $selectedStop) {
                    readColor(currentColorText)
                } onSelect: { index in
                    selectedStop = index
                    readColor(currentColorText)
                }
                .onChange(of: selectedStop) { _, _ in
                    readColor(currentColorText)
                }

                if gradient.kind != .radial {
                    DialAngleEditor(angle: Binding(
                        get: { self.gradient?.angle ?? gradient.angle },
                        set: { newAngle in
                            guard self.gradient != nil else { return }
                            self.gradient?.angle = newAngle
                            publishGradient()
                        }
                    ))
                }
                if gradient.kind != .linear {
                    DialGradientCenterEditor(gradient: Binding(
                        get: { self.gradient ?? gradient },
                        set: { newValue in
                            self.gradient = newValue
                            publishGradient()
                        }
                    ))
                }
            }

            DialColorPlane(
                color: color,
                space: planeSpace,
                onChange: { newColor in
                    commit(newColor)
                }
            )
            .frame(height: 150)

            DialColorSegmented(
                options: DialColorFormat.allCases.map { ($0.rawValue, $0.title) },
                selection: format.rawValue,
                onSelect: { raw in
                    guard let nextFormat = DialColorFormat(rawValue: raw) else { return }
                    commit(color, nextFormat: nextFormat)
                },
                fontSize: 11
            )

            channelSliders

            DialColorTrackSlider(
                title: "Opacity",
                value: color.a * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((color.a * 100).rounded()))%",
                track: AnyShapeStyle(opacityTrack),
                thumbColor: Color(dialColor: color)
            ) { nextOpacity in
                var next = color
                next.a = DialColorMath.clamp(nextOpacity / 100)
                commit(next)
            }

            TextField("CSS color", text: $outputDraft)
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.86))
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.black.opacity(0.28))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(outputInvalid ? Color.red.opacity(0.75) : Color.white.opacity(0.08), lineWidth: 1)
                )
                .focused($outputFocused)
                .onSubmit { acceptOutput() }
                .onChange(of: outputFocused) { _, focused in
                    if !focused {
                        outputDraft = currentColorText
                        outputInvalid = false
                    }
                }
                .onChange(of: outputDraft) { _, newValue in
                    let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    let validGrad = allowGradient && DialGradient.parse(trimmed) != nil
                    outputInvalid = !trimmed.isEmpty && DialColorMath.parseColor(trimmed) == nil && !validGrad
                }
                .onChange(of: value) { _, newValue in
                    if lastPublished == newValue {
                        lastPublished = nil
                        return
                    }
                    syncFromValue(newValue)
                }
                .onAppear {
                    syncFromValue(value, force: true)
                }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(white: 0.115))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 18, y: 6)
        .environment(\.colorScheme, .dark)
    }

    @ViewBuilder
    private var channelSliders: some View {
        switch format {
        case .hsl:
            let hsl = DialColorMath.hslComponents(color)
            DialColorTrackSlider(
                title: "Hue",
                value: hsl.h,
                range: 0...360,
                step: 1,
                label: "\(Int(hsl.h.rounded()))°",
                track: AnyShapeStyle(hueTrackGradient),
                thumbColor: Color(dialColor: DialColor(l: color.l, c: color.c, h: hsl.h, a: 1))
            ) { nextHue in
                commit(dialColorFromHSL(h: nextHue, s: hsl.s, l: hsl.l, a: color.a))
            }
            DialColorTrackSlider(
                title: "Saturation",
                value: hsl.s * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((hsl.s * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: dialColorFromHSL(h: hsl.h, s: t, l: hsl.l, a: 1))
                }),
                thumbColor: Color(dialColor: dialColorFromHSL(h: hsl.h, s: hsl.s, l: hsl.l, a: 1))
            ) { nextSat in
                commit(dialColorFromHSL(h: hsl.h, s: nextSat / 100, l: hsl.l, a: color.a))
            }
            DialColorTrackSlider(
                title: "Lightness",
                value: hsl.l * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((hsl.l * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: dialColorFromHSL(h: hsl.h, s: hsl.s, l: t, a: 1))
                }),
                thumbColor: Color(dialColor: dialColorFromHSL(h: hsl.h, s: hsl.s, l: hsl.l, a: 1))
            ) { nextLight in
                commit(dialColorFromHSL(h: hsl.h, s: hsl.s, l: nextLight / 100, a: color.a))
            }
        case .hsb:
            let hsb = DialColorMath.hsbComponents(color)
            DialColorTrackSlider(
                title: "Hue",
                value: hsb.h,
                range: 0...360,
                step: 1,
                label: "\(Int(hsb.h.rounded()))°",
                track: AnyShapeStyle(hueTrackGradient),
                thumbColor: Color(dialColor: DialColor(l: color.l, c: color.c, h: hsb.h, a: 1))
            ) { nextHue in
                commit(dialColorFromHSB(h: nextHue, s: hsb.s, b: hsb.b, a: color.a))
            }
            DialColorTrackSlider(
                title: "Saturation",
                value: hsb.s * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((hsb.s * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: dialColorFromHSB(h: hsb.h, s: t, b: hsb.b, a: 1))
                }),
                thumbColor: Color(dialColor: dialColorFromHSB(h: hsb.h, s: hsb.s, b: hsb.b, a: 1))
            ) { nextSat in
                commit(dialColorFromHSB(h: hsb.h, s: nextSat / 100, b: hsb.b, a: color.a))
            }
            DialColorTrackSlider(
                title: "Brightness",
                value: hsb.b * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((hsb.b * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: dialColorFromHSB(h: hsb.h, s: hsb.s, b: t, a: 1))
                }),
                thumbColor: Color(dialColor: dialColorFromHSB(h: hsb.h, s: hsb.s, b: hsb.b, a: 1))
            ) { nextBright in
                commit(dialColorFromHSB(h: hsb.h, s: hsb.s, b: nextBright / 100, a: color.a))
            }
        case .oklch:
            let chromaMax = 0.4
            DialColorTrackSlider(
                title: "Lightness",
                value: color.l * 100,
                range: 0...100,
                step: 0.5,
                label: "\(Int((color.l * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColor(l: t, c: color.c, h: color.h, a: 1))
                }),
                thumbColor: Color(dialColor: DialColor(l: color.l, c: color.c, h: color.h, a: 1))
            ) { nextLight in
                var next = color
                next.l = nextLight / 100
                commit(next)
            }
            DialColorTrackSlider(
                title: "Chroma",
                value: color.c,
                range: 0...chromaMax,
                step: 0.005,
                label: String(format: "%.2f", color.c),
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColor(l: color.l, c: t * chromaMax, h: color.h, a: 1))
                }),
                thumbColor: Color(dialColor: DialColor(l: color.l, c: color.c, h: color.h, a: 1))
            ) { nextChroma in
                var next = color
                next.c = nextChroma
                commit(next)
            }
            DialColorTrackSlider(
                title: "Hue",
                value: color.h,
                range: 0...360,
                step: 1,
                label: "\(Int(color.h.rounded()))°",
                track: AnyShapeStyle(hueTrackGradient),
                thumbColor: Color(dialColor: DialColor(l: color.l, c: color.c, h: color.h, a: 1))
            ) { nextHue in
                let currentMax = DialColorMath.maxChroma(l: color.l, h: color.h, space: planeSpace)
                let sat = currentMax > 0 ? DialColorMath.clamp(color.c / currentMax) : saturation
                saturation = sat
                var next = color
                next.h = nextHue
                next.c = sat * DialColorMath.maxChroma(l: next.l, h: next.h, space: planeSpace)
                commit(next)
            }
        case .p3:
            let rgb = DialColorMath.colorToRgb(color, space: .p3)
            DialColorTrackSlider(
                title: "Red",
                value: DialColorMath.clamp(rgb.0) * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((DialColorMath.clamp(rgb.0) * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColorMath.rgbToColor((t, DialColorMath.clamp(rgb.1), DialColorMath.clamp(rgb.2)), alpha: 1, space: .p3), space: .p3)
                }),
                thumbColor: Color(dialColor: color, space: .p3)
            ) { next in
                commit(DialColorMath.rgbToColor((next / 100, DialColorMath.clamp(rgb.1), DialColorMath.clamp(rgb.2)), alpha: color.a, space: .p3))
            }
            DialColorTrackSlider(
                title: "Green",
                value: DialColorMath.clamp(rgb.1) * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((DialColorMath.clamp(rgb.1) * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), t, DialColorMath.clamp(rgb.2)), alpha: 1, space: .p3), space: .p3)
                }),
                thumbColor: Color(dialColor: color, space: .p3)
            ) { next in
                commit(DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), next / 100, DialColorMath.clamp(rgb.2)), alpha: color.a, space: .p3))
            }
            DialColorTrackSlider(
                title: "Blue",
                value: DialColorMath.clamp(rgb.2) * 100,
                range: 0...100,
                step: 1,
                label: "\(Int((DialColorMath.clamp(rgb.2) * 100).rounded()))%",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), DialColorMath.clamp(rgb.1), t), alpha: 1, space: .p3), space: .p3)
                }),
                thumbColor: Color(dialColor: color, space: .p3)
            ) { next in
                commit(DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), DialColorMath.clamp(rgb.1), next / 100), alpha: color.a, space: .p3))
            }
        case .hex:
            let rgb = DialColorMath.colorToRgb(color, space: .srgb)
            DialColorTrackSlider(
                title: "Red",
                value: DialColorMath.clamp(rgb.0) * 255,
                range: 0...255,
                step: 1,
                label: "\(Int((DialColorMath.clamp(rgb.0) * 255).rounded()))",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColorMath.rgbToColor((t, DialColorMath.clamp(rgb.1), DialColorMath.clamp(rgb.2)), alpha: 1))
                }),
                thumbColor: Color(dialColor: color)
            ) { next in
                commit(DialColorMath.rgbToColor((next / 255, DialColorMath.clamp(rgb.1), DialColorMath.clamp(rgb.2)), alpha: color.a))
            }
            DialColorTrackSlider(
                title: "Green",
                value: DialColorMath.clamp(rgb.1) * 255,
                range: 0...255,
                step: 1,
                label: "\(Int((DialColorMath.clamp(rgb.1) * 255).rounded()))",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), t, DialColorMath.clamp(rgb.2)), alpha: 1))
                }),
                thumbColor: Color(dialColor: color)
            ) { next in
                commit(DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), next / 255, DialColorMath.clamp(rgb.2)), alpha: color.a))
            }
            DialColorTrackSlider(
                title: "Blue",
                value: DialColorMath.clamp(rgb.2) * 255,
                range: 0...255,
                step: 1,
                label: "\(Int((DialColorMath.clamp(rgb.2) * 255).rounded()))",
                track: AnyShapeStyle(channelGradient { t in
                    Color(dialColor: DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), DialColorMath.clamp(rgb.1), t), alpha: 1))
                }),
                thumbColor: Color(dialColor: color)
            ) { next in
                commit(DialColorMath.rgbToColor((DialColorMath.clamp(rgb.0), DialColorMath.clamp(rgb.1), next / 255), alpha: color.a))
            }
        }
    }

    private func channelGradient(_ colorAt: (Double) -> Color) -> LinearGradient {
        let count = 16
        let stops = (0...count).map { index in
            let t = Double(index) / Double(count)
            return Gradient.Stop(color: colorAt(t), location: CGFloat(t))
        }
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }

    private func dialColorFromHSL(h: Double, s: Double, l: Double, a: Double) -> DialColor {
        let hue = DialColorMath.wrapHue(h)
        let sat = DialColorMath.clamp(s)
        let light = DialColorMath.clamp(l)
        let alpha = sat * min(light, 1 - light)
        func channel(_ n: Double) -> Double {
            let k = (n + hue / 30).truncatingRemainder(dividingBy: 12)
            return light - alpha * max(-1, min(k - 3, 9 - k, 1))
        }
        return DialColorMath.rgbToColor((channel(0), channel(8), channel(4)), alpha: a)
    }

    private func dialColorFromHSB(h: Double, s: Double, b: Double, a: Double) -> DialColor {
        let hue = DialColorMath.wrapHue(h)
        let sat = DialColorMath.clamp(s)
        let bri = DialColorMath.clamp(b)
        let c = bri * sat
        let hPrime = hue / 60
        let x = c * (1 - abs(hPrime.truncatingRemainder(dividingBy: 2) - 1))
        let m = bri - c
        let rgb: (Double, Double, Double)
        switch Int(hPrime) % 6 {
        case 0: rgb = (c + m, x + m, m)
        case 1: rgb = (x + m, c + m, m)
        case 2: rgb = (m, c + m, x + m)
        case 3: rgb = (m, x + m, c + m)
        case 4: rgb = (x + m, m, c + m)
        default: rgb = (c + m, m, x + m)
        }
        return DialColorMath.rgbToColor(rgb, alpha: a)
    }

    private var hueTrackGradient: LinearGradient {
        let space = planeSpace
        let max = DialColorMath.maxChroma(l: color.l, h: color.h, space: space)
        let sat = max > 0 ? DialColorMath.clamp(color.c / max) : saturation
        let stops = (0...36).map { index -> Gradient.Stop in
            let h = Double(index) * 10
            let c = sat * DialColorMath.maxChroma(l: color.l, h: h, space: space)
            let sample = DialColor(l: color.l, c: c, h: h, a: 1)
            return Gradient.Stop(color: Color(dialColor: sample), location: CGFloat(index) / 36
            )
        }
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }

    private var opacityTrack: LinearGradient {
        let rgb = DialColorMath.colorToRgb(color, space: .srgb)
        let base = Color(.sRGB, red: DialColorMath.clamp(rgb.0), green: DialColorMath.clamp(rgb.1), blue: DialColorMath.clamp(rgb.2), opacity: 1)
        return LinearGradient(
            colors: [Color(.sRGB, red: DialColorMath.clamp(rgb.0), green: DialColorMath.clamp(rgb.1), blue: DialColorMath.clamp(rgb.2), opacity: 0), base],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private func syncFromValue(_ newValue: String, force: Bool = false) {
        if !force, currentColorText == newValue { return }
        let parsedGradient = allowGradient ? DialGradient.parse(newValue) : nil
        gradient = parsedGradient
        if let parsedGradient {
            selectedStop = min(selectedStop, max(0, parsedGradient.stops.count - 1))
            readColor(parsedGradient.stops[selectedStop].color)
        } else {
            selectedStop = 0
            readColor(newValue)
        }
        outputDraft = newValue
        outputInvalid = false
    }

    private func readColor(_ text: String) {
        if let parsed = DialColorMath.parseColor(text) {
            color = DialColor(l: parsed.l, c: parsed.c, h: parsed.c < 1e-7 ? color.h : parsed.h, a: parsed.a)
        }
        format = DialColorMath.colorFormat(text)
        let max = DialColorMath.maxChroma(l: color.l, h: color.h, space: planeSpace)
        if max > 0 { saturation = DialColorMath.clamp(color.c / max) }
    }

    private func publish(_ nextValue: String) {
        let changed = nextValue != value
        if changed {
            lastPublished = nextValue
            value = nextValue
        }
        outputDraft = nextValue
        outputInvalid = false
    }

    private func publishGradient() {
        guard let gradient else { return }
        publish(gradient.css)
    }

    private func writeColor(_ colorText: String) {
        if gradient != nil {
            guard gradient!.stops.indices.contains(selectedStop) else { return }
            gradient!.stops[selectedStop].color = colorText
            publishGradient()
        } else {
            publish(colorText)
        }
    }

    private func commit(_ next: DialColor, nextFormat: DialColorFormat? = nil) {
        let targetFormat = nextFormat ?? format
        format = targetFormat
        let targetSpace: DialColorSpace = targetFormat == .p3 ? .p3 : .srgb
        let fitted = targetFormat == .oklch ? next : DialColorMath.fitGamut(next, space: targetSpace)
        color = fitted
        let max = DialColorMath.maxChroma(l: fitted.l, h: fitted.h, space: targetSpace)
        if max > 0 { saturation = DialColorMath.clamp(fitted.c / max) }
        writeColor(DialColorMath.formatColor(fitted, format: targetFormat))
    }

    private func switchMode(_ mode: String) {
        if mode == "solid" {
            guard gradient != nil else { return }
            previousGradient = gradient
            let nextColor = currentColorText
            gradient = nil
            readColor(nextColor)
            publish(nextColor)
            return
        }
        guard let nextKind = DialGradientKind(rawValue: mode) else { return }
        if var currentGradient = gradient {
            currentGradient.kind = nextKind
            gradient = currentGradient
            publishGradient()
            return
        }
        let solid = DialColorMath.parseColor(value) != nil ? value : DialColorMath.formatColor(color, format: format)
        if var restored = previousGradient {
            restored.kind = nextKind
            gradient = restored
        } else {
            selectedStop = 0
            let transparent = DialColorMath.formatColor(DialColor(l: color.l, c: color.c, h: color.h, a: color.a > 0 ? 0 : 1), format: format)
            gradient = DialGradient(
                kind: nextKind,
                angle: nextKind == .conic ? 0 : 90,
                centerX: 50,
                centerY: 50,
                shape: .ellipse,
                stops: [
                    DialGradientStop(color: solid, position: 0),
                    DialGradientStop(color: transparent, position: 100)
                ]
            )
        }
        writeColor(solid)
    }

    private func acceptOutput() {
        let trimmed = outputDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let nextGradient = allowGradient ? DialGradient.parse(trimmed) : nil
        if nextGradient == nil && DialColorMath.parseColor(trimmed) == nil {
            outputInvalid = true
            return
        }
        gradient = nextGradient
        previousGradient = nil
        selectedStop = 0
        if let nextGradient {
            readColor(nextGradient.stops[0].color)
        } else {
            readColor(trimmed)
        }
        publish(trimmed)
    }
}

// MARK: - Row components

private struct DialGradientFill: View {
    let gradient: DialGradient

    var body: some View {
        switch gradient.kind {
        case .linear:
            LinearGradient(
                stops: stops,
                startPoint: startPoint(angle: gradient.angle),
                endPoint: endPoint(angle: gradient.angle)
            )
        case .radial:
            RadialGradient(
                stops: stops,
                center: UnitPoint(x: gradient.centerX / 100, y: gradient.centerY / 100),
                startRadius: 0,
                endRadius: 90
            )
        case .conic:
            AngularGradient(
                stops: stops,
                center: UnitPoint(x: gradient.centerX / 100, y: gradient.centerY / 100),
                angle: .degrees(gradient.angle)
            )
        }
    }

    private var stops: [Gradient.Stop] {
        gradient.stops.map { stop in
            Gradient.Stop(
                color: Color(dialCSS: stop.color),
                location: CGFloat(DialColorMath.clamp(stop.position / 100))
            )
        }
    }

    private func startPoint(angle: Double) -> UnitPoint {
        let radians = angle * .pi / 180
        let dx = sin(radians) * 0.5
        let dy = cos(radians) * 0.5
        return UnitPoint(x: 0.5 - dx, y: 0.5 + dy)
    }

    private func endPoint(angle: Double) -> UnitPoint {
        let radians = angle * .pi / 180
        let dx = sin(radians) * 0.5
        let dy = cos(radians) * 0.5
        return UnitPoint(x: 0.5 + dx, y: 0.5 - dy)
    }
}

private struct DialColorSegmented: View {
    let options: [(String, String)]
    let selection: String
    let onSelect: (String) -> Void
    var fontSize: CGFloat = 12

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let value = option.0
                let title = option.1
                Button {
                    onSelect(value)
                } label: {
                    Text(title)
                        .font(.system(size: fontSize, weight: selection == value ? .semibold : .medium))
                        .foregroundStyle(selection == value ? Color.white : Color.white.opacity(0.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .frame(height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(selection == value ? Color.white.opacity(0.16) : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }
}

private struct DialColorPlane: View {
    let color: DialColor
    let space: DialColorSpace
    let onChange: (DialColor) -> Void

    @State private var dragSaturation: Double?
    @State private var dragLightness: Double?

    private var saturation: Double {
        let max = DialColorMath.maxChroma(l: color.l, h: color.h, space: space)
        return max > 0 ? DialColorMath.clamp(color.c / max) : 0
    }

    var body: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width)
            let height = max(1, proxy.size.height)
            let plane = DialColorPlaneCache.shared.image(hue: color.h, space: space)
            ZStack(alignment: .topLeading) {
                if let plane {
                    Image(decorative: plane, scale: 1)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: width, height: height)
                } else {
                    Color.black
                }
                Circle()
                    .fill(Color(dialColor: DialColor(l: color.l, c: color.c, h: color.h, a: 1)))
                    .frame(width: 16, height: 16)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 2.5))
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                    .position(
                        x: min(max(saturation * width, 8), width - 8),
                        y: min(max((1 - color.l) * height, 8), height - 8)
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let sat = DialColorMath.clamp(Double(gesture.location.x / width))
                        let l = 1 - DialColorMath.clamp(Double(gesture.location.y / height))
                        dragSaturation = sat
                        dragLightness = l
                        var next = color
                        next.l = l
                        next.c = sat * DialColorMath.maxChroma(l: l, h: color.h, space: space)
                        onChange(next)
                    }
                    .onEnded { _ in
                        dragSaturation = nil
                        dragLightness = nil
                    }
            )
            .accessibilityLabel("Color field")
        }
    }
}

private final class DialColorPlaneCache {
    static let shared = DialColorPlaneCache()
    private let lock = NSLock()
    private var cache: [String: CGImage] = [:]
    private var order: [String] = []

    func image(hue: Double, space: DialColorSpace) -> CGImage? {
        let roundedHue = (DialColorMath.wrapHue(hue) * 2).rounded() / 2
        let key = "\(roundedHue)-\(space.rawValue)"
        lock.lock()
        if let cached = cache[key] {
            lock.unlock()
            return cached
        }
        lock.unlock()
        let image = makeImage(hue: roundedHue, space: space)
        if let image {
            lock.lock()
            cache[key] = image
            order.append(key)
            while order.count > 28 {
                let old = order.removeFirst()
                cache.removeValue(forKey: old)
            }
            lock.unlock()
        }
        return image
    }

    private func makeImage(hue: Double, space: DialColorSpace) -> CGImage? {
        let width = 96
        let height = 64
        var bytes = [UInt8](repeating: 255, count: width * height * 4)
        for y in 0..<height {
            let l = 1 - Double(y) / Double(height - 1)
            let max = DialColorMath.maxChroma(l: l, h: hue, space: space)
            for x in 0..<width {
                let c = Double(x) / Double(width - 1) * max
                let sample = DialColor(l: l, c: c, h: hue, a: 1)
                let rgb = DialColorMath.colorToRgb(sample, space: space)
                let index = (y * width + x) * 4
                bytes[index] = UInt8(DialColorMath.clamp(rgb.0) * 255)
                bytes[index + 1] = UInt8(DialColorMath.clamp(rgb.1) * 255)
                bytes[index + 2] = UInt8(DialColorMath.clamp(rgb.2) * 255)
            }
        }
        let data = Data(bytes) as CFData
        guard let provider = CGDataProvider(data: data),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let image = CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                provider: provider,
                decode: nil,
                shouldInterpolate: true,
                intent: .defaultIntent
              )
        else { return nil }
        return image
    }
}

private struct DialColorTrackSlider: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
    let label: String
    let track: AnyShapeStyle
    let thumbColor: Color
    let onChange: (Double) -> Void

    @State private var isEditing = false
    @State private var draft = ""
    @State private var originalValue = 0.0
    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            titleLabel
            trackView
            valueControl
        }
        .frame(height: 24)
    }

    private var titleLabel: some View {
        Text(title)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color.white.opacity(0.65))
            .lineLimit(1)
            .frame(width: 62, alignment: .leading)
    }

    private var trackView: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width)
            let fraction = DialColorMath.clamp((value - range.lowerBound) / max(1e-9, range.upperBound - range.lowerBound))
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(track)
                    .frame(height: 8)
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5)
                    .frame(height: 8)
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(thumbColor)
                    .frame(width: 14, height: 18)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.white, lineWidth: 2)
                    )
                    .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                    .offset(x: min(max(fraction * width - 7, 0), width - 14))
            }
            .frame(width: width, height: 22)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let fraction = DialColorMath.clamp(Double(gesture.location.x / width))
                        let raw = range.lowerBound + fraction * (range.upperBound - range.lowerBound)
                        let clamped = snap(raw)
                        if abs(clamped - value) > 0.0001 { onChange(clamped) }
                    }
            )
        }
        .frame(height: 22)
    }

    @ViewBuilder
    private var valueControl: some View {
        Group {
            if isEditing {
                editorField
            } else {
                valueLabel
            }
        }
        .frame(width: 48, alignment: .trailing)
    }

    private var editorField: some View {
        TextField("", text: $draft)
            .textFieldStyle(.plain)
            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.trailing)
            .padding(.horizontal, 4)
            .frame(width: 48, height: 22)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.white.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Color.accentColor.opacity(0.8), lineWidth: 1)
            )
            .focused($fieldFocused)
            .onSubmit { commitDraft() }
            .onKeyPress(.upArrow, phases: [.down, .repeat]) { press in
                nudge(direction: 1, shift: press.modifiers.contains(.shift))
                return .handled
            }
            .onKeyPress(.downArrow, phases: [.down, .repeat]) { press in
                nudge(direction: -1, shift: press.modifiers.contains(.shift))
                return .handled
            }
            .onKeyPress(.escape, phases: .down) { _ in
                cancelEditing()
                return .handled
            }
            .onChange(of: fieldFocused) { _, focused in
                if !focused && isEditing { commitDraft() }
            }
    }

    private var valueLabel: some View {
        Text(label)
            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
            .foregroundStyle(Color.white.opacity(0.72))
            .frame(width: 48, height: 22, alignment: .trailing)
            .monospacedDigit()
            .contentShape(Rectangle())
            .onTapGesture(count: 2) { beginEditing() }
            .help("Double-click to edit")
    }

    private func snap(_ raw: Double) -> Double {
        let clamped = min(range.upperBound, max(range.lowerBound, raw))
        guard step > 0 else { return clamped }
        let snapped = ((clamped - range.lowerBound) / step).rounded() * step + range.lowerBound
        return min(range.upperBound, max(range.lowerBound, snapped))
    }

    private func draftText(for value: Double) -> String {
        let digits: Int
        if step >= 1 { digits = 0 }
        else if step >= 0.1 { digits = 1 }
        else if step >= 0.01 { digits = 2 }
        else { digits = 3 }
        var text = String(format: "%.\(digits)f", value)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text
    }

    private func beginEditing() {
        originalValue = value
        draft = draftText(for: value)
        isEditing = true
        DispatchQueue.main.async { fieldFocused = true }
    }

    private func nudge(direction: Double, shift: Bool) {
        let delta = step * (shift ? 10 : 1)
        let next = snap(value + direction * delta)
        if abs(next - value) > 0.00001 {
            onChange(next)
        }
        draft = draftText(for: next)
    }

    private func commitDraft() {
        let filtered = draft.filter { "0123456789.-".contains($0) }
        if let parsed = Double(filtered), parsed.isFinite {
            let next = snap(parsed)
            if abs(next - value) > 0.00001 {
                onChange(next)
            }
        }
        isEditing = false
        fieldFocused = false
    }

    private func cancelEditing() {
        if abs(originalValue - value) > 0.00001 {
            onChange(originalValue)
        }
        isEditing = false
        fieldFocused = false
    }
}

private struct DialGradientTrackEditor: View {
    @Binding var gradient: DialGradient
    @Binding var selected: Int
    let onColorChange: () -> Void
    let onSelect: (Int) -> Void

    @State private var dragStartPosition: Double?

    private let handleSize: CGFloat = 16

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                GeometryReader { proxy in
                    let width = max(1, proxy.size.width)
                    ZStack(alignment: .leading) {
                        DialCheckerboard(cornerRadius: 6)
                        LinearGradient(
                            stops: gradient.stops.map { stop in
                                Gradient.Stop(
                                    color: Color(dialCSS: stop.color),
                                    location: CGFloat(DialColorMath.clamp(stop.position / 100))
                                )
                            },
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                        ForEach(Array(gradient.stops.enumerated()), id: \.offset) { index, stop in
                            DialGradientStopHandle(
                                color: stop.color,
                                selected: index == selected,
                                size: handleSize
                            )
                            .frame(width: handleSize, height: handleSize)
                            .position(
                                x: min(max(CGFloat(stop.position / 100) * width, handleSize / 2), width - handleSize / 2),
                                y: proxy.size.height / 2
                            )
                            .highPriorityGesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { gesture in
                                        if dragStartPosition == nil {
                                            dragStartPosition = stop.position
                                            if selected != index {
                                                selected = index
                                                onSelect(index)
                                            }
                                        }
                                        let position = Double(gesture.location.x / width) * 100
                                        gradient.moveStop(index, to: position)
                                    }
                                    .onEnded { _ in
                                        dragStartPosition = nil
                                    }
                            )
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { gesture in
                                let position = Double(gesture.location.x / width) * 100
                                gradient.insertStop(at: position)
                                selected = gradient.stops.firstIndex(where: { abs($0.position - position) < 0.001 }) ?? selected
                                onSelect(selected)
                            }
                    )
                }
                .frame(height: 22)

                Button {
                    addStop()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .help("Add color stop")

                Button {
                    selected = gradient.removeSelectedStop(selected)
                    onColorChange()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .disabled(gradient.stops.count <= 2)
                .opacity(gradient.stops.count <= 2 ? 0.35 : 1)
                .help("Remove color stop")
            }
            .frame(height: 24)
        }
    }

    private func addStop() {
        let positions = [0] + gradient.stops.map(\.position) + [100]
        var widest = 0
        var widestGap = -1.0
        for index in 1..<(positions.count - 1) {
            let gap = positions[index + 1] - positions[index]
            if gap > widestGap {
                widestGap = gap
                widest = index
            }
        }
        let position = (positions[widest] + positions[widest + 1]) / 2
        gradient.insertStop(at: position)
        selected = gradient.stops.firstIndex(where: { abs($0.position - position) < 0.001 }) ?? selected
        onColorChange()
    }
}

private struct DialGradientStopHandle: View {
    let color: String
    let selected: Bool
    let size: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(Color(dialCSS: color))
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(selected ? Color.white : Color.white.opacity(0.35), lineWidth: selected ? 2 : 1)
            )
            .shadow(color: .black.opacity(selected ? 0.4 : 0.2), radius: 2, y: 1)
    }
}

private struct DialCheckerboard: View {
    let cornerRadius: CGFloat

    var body: some View {
        Canvas { context, size in
            let tile: CGFloat = 6
            let columns = Int(ceil(size.width / tile))
            let rows = Int(ceil(size.height / tile))
            for row in 0..<rows {
                for column in 0..<columns {
                    let color: Color = (row + column).isMultiple(of: 2) ? Color.white.opacity(0.72) : Color(white: 0.78)
                    let rect = CGRect(x: CGFloat(column) * tile, y: CGFloat(row) * tile, width: tile, height: tile)
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        )
    }
}

private struct DialAngleEditor: View {
    @Binding var angle: Double

    var body: some View {
        HStack(spacing: 8) {
            Text("Angle")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.65))
            Spacer()
            Text("\(Int(angle.rounded()))°")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.8))
            GeometryReader { proxy in
                let size = min(proxy.size.width, proxy.size.height)
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.08))
                    Circle()
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                    Rectangle()
                        .fill(Color.white.opacity(0.85))
                        .frame(width: 2, height: size * 0.34)
                        .offset(y: -size * 0.17)
                        .rotationEffect(.degrees(-angle))
                }
                .frame(width: size, height: size)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            let dx = gesture.location.x - proxy.size.width / 2
                            let dy = gesture.location.y - proxy.size.height / 2
                            if abs(dx) < 0.01 && abs(dy) < 0.01 { return }
                            let degrees = atan2(dy, dx) * 180 / .pi + 90
                            let normalized = DialColorMath.wrapHue(degrees)
                            let snapped = abs(normalized - angle) > 0.1 ? normalized : angle
                            if snapped != angle { angle = snapped }
                        }
                )
            }
            .frame(width: 22, height: 22)
        }
        .frame(height: 26)
    }
}

private struct DialGradientCenterEditor: View {
    @Binding var gradient: DialGradient

    var body: some View {
        HStack(spacing: 8) {
            Text("Center")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.65))
            Spacer()
            HStack(spacing: 4) {
                Text("X")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.45))
                TextField("50", value: centerXBinding, format: .number.precision(.fractionLength(0)))
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .multilineTextAlignment(.trailing)
                    .padding(.horizontal, 5)
                    .frame(width: 36, height: 22)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.white.opacity(0.08)))
            }
            HStack(spacing: 4) {
                Text("Y")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.45))
                TextField("50", value: centerYBinding, format: .number.precision(.fractionLength(0)))
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .multilineTextAlignment(.trailing)
                    .padding(.horizontal, 5)
                    .frame(width: 36, height: 22)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.white.opacity(0.08)))
            }
        }
        .frame(height: 26)
    }

    private var centerXBinding: Binding<Double> {
        Binding(
            get: { gradient.centerX },
            set: { gradient.centerX = DialColorMath.clamp($0, min: 0, max: 100) }
        )
    }

    private var centerYBinding: Binding<Double> {
        Binding(
            get: { gradient.centerY },
            set: { gradient.centerY = DialColorMath.clamp($0, min: 0, max: 100) }
        )
    }
}

private extension Color {
    init(dialCSS value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if let gradient = DialGradient.parse(trimmed) {
            if let first = gradient.stops.first?.color, let parsed = DialColorMath.parseColor(first) {
                self.init(dialColor: parsed)
            } else {
                self = .gray
            }
            return
        }
        if let parsed = DialColorMath.parseColor(trimmed) {
            self.init(dialColor: parsed)
        } else {
            self = .gray
        }
    }

    init(dialColor color: DialColor, space: DialColorSpace = .srgb) {
        let rgb = DialColorMath.colorToRgb(DialColorMath.fitGamut(color, space: space), space: space)
        let r = DialColorMath.clamp(rgb.0)
        let g = DialColorMath.clamp(rgb.1)
        let b = DialColorMath.clamp(rgb.2)
        if space == .p3 {
            self.init(.displayP3, red: r, green: g, blue: b, opacity: DialColorMath.clamp(color.a))
        } else {
            self.init(.sRGB, red: r, green: g, blue: b, opacity: DialColorMath.clamp(color.a))
        }
    }
}
