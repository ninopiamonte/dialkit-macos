import XCTest
@testable import DialkitmacOSCore

final class DialColorTests: XCTestCase {
    func testParsesAndFormatsHexRGBAndHsl() {
        let hex = DialColorMath.parseColor("#ff8800")
        XCTAssertNotNil(hex)
        XCTAssertEqual(DialColorMath.formatColor(hex!, format: .hex), "#ff8800")
        XCTAssertNotNil(DialColorMath.parseColor("rgb(255 136 0 / 50%)"))
        XCTAssertNotNil(DialColorMath.parseColor("rgba(255, 136, 0, 0.5)"))
        XCTAssertNotNil(DialColorMath.parseColor("hsl(30 100% 50%)"))
        XCTAssertNotNil(DialColorMath.parseColor("transparent"))
        XCTAssertNil(DialColorMath.parseColor("#12"))
    }

    func testParsesAndFormatsHSLAndHSB() {
        let red = DialColorMath.parseColor("hsl(0 100% 50%)")!
        let hsl = DialColorMath.formatColor(red, format: .hsl)
        XCTAssertTrue(hsl.hasPrefix("hsl("))
        XCTAssertNotNil(DialColorMath.parseColor(hsl))
        let hsb = DialColorMath.formatColor(red, format: .hsb)
        XCTAssertTrue(hsb.hasPrefix("hsb("))
        let parsedHSB = DialColorMath.parseColor("hsb(120 100% 100%)")
        XCTAssertNotNil(parsedHSB)
        XCTAssertEqual(DialColorMath.formatColor(parsedHSB!, format: .hex), "#00ff00")
        XCTAssertEqual(DialColorMath.colorFormat(hsl), .hsl)
        XCTAssertEqual(DialColorMath.colorFormat(hsb), .hsb)
    }

    func testFormatsOKLCHAndDisplayP3() {
        let red = DialColorMath.parseColor("#ff0000")!
        let oklch = DialColorMath.formatColor(red, format: .oklch)
        XCTAssertTrue(oklch.hasPrefix("oklch("))
        XCTAssertNotNil(DialColorMath.parseColor(oklch))
        let p3 = DialColorMath.formatColor(red, format: .p3)
        XCTAssertTrue(p3.hasPrefix("color(display-p3 "))
        XCTAssertNotNil(DialColorMath.parseColor(p3))
        XCTAssertEqual(DialColorMath.colorFormat(oklch), .oklch)
        XCTAssertEqual(DialColorMath.colorFormat(p3), .p3)
    }

    func testParsesAndSerializesGradients() {
        let linear = DialGradient.parse("linear-gradient(120deg, #283568, #ffce82)")
        XCTAssertEqual(linear?.kind, .linear)
        XCTAssertEqual(linear?.angle, 120)
        XCTAssertEqual(linear?.stops.count, 2)
        XCTAssertEqual(linear?.stops.first?.position, 0)
        XCTAssertEqual(linear?.stops.last?.position, 100)

        let radial = DialGradient.parse("radial-gradient(circle at 25% 75%, #fff, #000)")
        XCTAssertEqual(radial?.kind, .radial)
        XCTAssertEqual(radial?.shape, .circle)
        XCTAssertEqual(radial?.centerX, 25)
        XCTAssertEqual(radial?.centerY, 75)

        let conic = DialGradient.parse("conic-gradient(from 45deg at 50% 50%, #fff 0%, #000 100%)")
        XCTAssertEqual(conic?.kind, .conic)
        XCTAssertEqual(conic?.angle, 45)
        XCTAssertEqual(conic?.css, "conic-gradient(from 45deg at 50% 50%, #fff 0%, #000 100%)")
        XCTAssertNotNil(DialGradient.parse(linear!.css))
    }

    func testGradientHelpers() {
        var gradient = DialGradient.parse("linear-gradient(90deg, #000 0%, #fff 100%)")!
        gradient.insertStop(at: 50)
        XCTAssertEqual(gradient.stops.count, 3)
        XCTAssertEqual(gradient.stops[1].position, 50)
        let removed = gradient.removeSelectedStop(1)
        XCTAssertEqual(gradient.stops.count, 2)
        XCTAssertEqual(removed, 1)
        XCTAssertTrue(DialGradient.isColorValue("#ff1c00"))
        XCTAssertTrue(DialGradient.isColorValue("linear-gradient(90deg, #000, #fff)"))
    }

    func testColorControlAcceptsGradients() {
        struct Model: Codable, Equatable {
            var fill: String = DialGradient.defaultGradient
        }
        let control = DialControl<Model>.color("fill", keyPath: \.fill)
        var model = Model()
        control.node.normalize(current: &model, fallback: Model())
        XCTAssertEqual(model.fill, DialGradient.defaultGradient)
    }
}
