import XCTest
import DialkitmacOSProtocol
@testable import DialkitmacOSCore

@MainActor
final class DialKitV3ControlsTests: XCTestCase {
    struct Model: Codable, Equatable {
        var opacity: Double = 0.5
        var fade = DialRange(150, 20)
        var tilt: Double = 370
        var scale = DialVector(1, 1, 1)
        var count = 99
        var seed = -10
        var travel: Double = 2
        var visible = true
        var mode = "grid"
        var title = "Hello"
        var accent = "#FF0000"
        var nestedOpacity: Double = 0.4
        var nestedTilt: Double = 10
    }

    private func makeControls() -> [DialControl<Model>] {
        [
            .slider("opacity", keyPath: \.opacity, range: 0...1, step: 0.1),
            .range("fade", keyPath: \.fade, bounds: 0...100, step: 1, unit: "%"),
            .angle("tilt", keyPath: \.tilt, step: 1),
            .vector(
                "scale", keyPath: \.scale,
                labels: ["X", "Y", "Z"],
                min: [0, 0, 0], max: [2, 2, 2], step: [0.1, 0.1, 0.1], linked: true
            ),
            .stepper("count", keyPath: \.count, range: 1...12, step: 2),
            .seed("seed", keyPath: \.seed, range: 0...999),
            .progress("travel", keyPath: \.travel, duration: 2),
            .toggle("visible", keyPath: \.visible),
            .select("mode", keyPath: \.mode, options: ["grid", "list"]),
            .text("title", keyPath: \.title),
            .color("accent", keyPath: \.accent),
            .group("nested", children: [
                .slider("opacity", keyPath: \.nestedOpacity, range: 0...1, step: 0.1),
                .angle("tilt", keyPath: \.nestedTilt, step: 5)
            ]),
            .monitor("live", read: { $0.opacity * 2 })
        ]
    }

    override func setUp() {
        super.setUp()
        DialStore.shared.resetForTesting()
    }

    func testNormalizationClampsAndWrapsNewValueControls() {
        let panel = DialPanelState(name: "V3", initial: Model(), controls: makeControls())
        XCTAssertEqual(panel.values.fade, DialRange(20, 100))
        XCTAssertEqual(panel.values.tilt, 10, accuracy: 0.0001)
        XCTAssertEqual(panel.values.scale.values, [1, 1, 1])
        XCTAssertEqual(panel.values.count, 12) // 99 clamps to 12
        XCTAssertEqual(panel.values.seed, 0)
        XCTAssertEqual(panel.values.travel, 1)
        XCTAssertEqual(panel.values.nestedTilt, 10)
    }

    private func makePanel() -> DialPanelState<Model> {
        var model = Model()
        model.fade = DialRange(20, 80)
        model.tilt = 35
        model.count = 4
        model.seed = 42
        model.travel = 0.4
        model.scale = DialVector(1, 1, 1)
        return DialPanelState(name: "V3", initial: model, controls: makeControls())
    }

    func testRemoteSnapshotCarriesV3ControlKinds() {
        let panel = makePanel()
        let snapshot = DialStore.shared.remoteSnapshot(appName: "Test")
        guard let panelSnapshot = snapshot.panels.first(where: { $0.id == panel.id }) else {
            return XCTFail("Missing panel snapshot")
        }
        let byPath = Dictionary(uniqueKeysWithValues: panelSnapshot.controls.map { ($0.path, $0.kind) })
        XCTAssertEqual(byPath["fade"], .range(start: 20, end: 80, lowerBound: 0, upperBound: 100, step: 1, unit: "%"))
        XCTAssertEqual(byPath["tilt"], .angle(value: 35, step: 1, unit: "°"))
        XCTAssertEqual(byPath["scale"], .vector(
            value: [1, 1, 1],
            axes: [
                DialKitVectorAxisSnapshot(label: "X", lowerBound: 0, upperBound: 2, step: 0.1, unit: nil),
                DialKitVectorAxisSnapshot(label: "Y", lowerBound: 0, upperBound: 2, step: 0.1, unit: nil),
                DialKitVectorAxisSnapshot(label: "Z", lowerBound: 0, upperBound: 2, step: 0.1, unit: nil)
            ],
            linked: true
        ))
        XCTAssertEqual(byPath["count"], .stepper(value: 5, lowerBound: 1, upperBound: 12, step: 2))
        XCTAssertEqual(byPath["seed"], .seed(value: 42, lowerBound: 0, upperBound: 999))
        XCTAssertEqual(byPath["travel"], .progress(value: 0.4, duration: 2, loops: false))
        XCTAssertEqual(byPath["live"], .monitor(value: 1.0, lowerBound: nil, upperBound: nil, decimals: 2, unit: nil))
        XCTAssertTrue(snapshot.panels.allSatisfy { $0.controls.allSatisfy { $0.kind.isValid } })
    }

    func testRemoteEditsValidateAndApplyNewValues() {
        let panel = makePanel()
        XCTAssertTrue(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "fade", value: .range(start: 90, end: 10)))
        XCTAssertEqual(panel.values.fade, DialRange(10, 90))
        XCTAssertTrue(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "tilt", value: .number(-30)))
        XCTAssertEqual(panel.values.tilt, 330, accuracy: 0.0001)
        XCTAssertTrue(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "scale", value: .vector([2.4, -1, 1.23])))
        XCTAssertEqual(panel.values.scale.values, [2, 0, 1.2])
        XCTAssertTrue(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "count", value: .integer(7)))
        XCTAssertEqual(panel.values.count, 7)
        XCTAssertTrue(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "seed", value: .integer(500)))
        XCTAssertEqual(panel.values.seed, 500)
        XCTAssertTrue(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "travel", value: .number(0.6)))
        XCTAssertEqual(panel.values.travel, 0.6, accuracy: 0.0001)
        XCTAssertFalse(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "scale", value: .vector([1, 1])))
        XCTAssertFalse(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "live", value: .number(1)))
        XCTAssertFalse(DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "fade", value: .number(3)))
    }

    func testResetControlsRestoresDefaultsForSelectedPathAndHonorsLocks() {
        let panel = makePanel()
        DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "opacity", value: .number(0.9))
        DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "nested.opacity", value: .number(0.1))
        DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "nested.tilt", value: .number(200))
        DialStore.shared.setRemoteControlValue(panelID: panel.id, path: "fade", value: .range(start: 5, end: 50))

        // Reset only the nested folder, keeping its locked tilt.
        XCTAssertTrue(DialStore.shared.resetRemoteControls(panelID: panel.id, paths: ["nested"], excluding: ["nested.tilt"]))
        XCTAssertEqual(panel.values.nestedOpacity, 0.4)
        XCTAssertEqual(panel.values.nestedTilt, 200, accuracy: 0.0001)
        XCTAssertEqual(panel.values.opacity, 0.9, accuracy: 0.0001)
        XCTAssertEqual(panel.values.fade, DialRange(5, 50))

        // Reset everything but the locked fade control.
        XCTAssertTrue(DialStore.shared.resetRemoteControls(panelID: panel.id, paths: nil, excluding: ["fade"]))
        XCTAssertEqual(panel.values.opacity, 0.5, accuracy: 0.0001)
        XCTAssertEqual(panel.values.fade, DialRange(5, 50))
        XCTAssertEqual(panel.values.tilt, 35, accuracy: 0.0001)
    }

    func testRandomizeControlsFollowsRangesStepsAndHonorsLocks() {
        let panel = makePanel()
        let lockedFade = panel.values.fade
        let lockedTitle = panel.values.title
        XCTAssertTrue(DialStore.shared.randomizeRemoteControls(
            panelID: panel.id,
            paths: nil,
            excluding: ["fade", "title", "live", "travel"]
        ))
        XCTAssertEqual(panel.values.fade, lockedFade)
        XCTAssertEqual(panel.values.title, lockedTitle)
        XCTAssertTrue((0...1).contains(panel.values.opacity))
        XCTAssertEqual(panel.values.tilt.truncatingRemainder(dividingBy: 1), 0, accuracy: 0.0001)
        XCTAssertTrue((0...2).contains(panel.values.scale.x))
        XCTAssertEqual(panel.values.count % 2, 1)
        XCTAssertTrue((1...12).contains(panel.values.count))
        XCTAssertTrue((0...999).contains(panel.values.seed))
        XCTAssertTrue(["grid", "list"].contains(panel.values.mode))
        XCTAssertTrue(panel.values.accent.hasPrefix("#") && panel.values.accent.count == 7)
    }

    func testMonitorIsReadOnlyAndReportsLiveValue() {
        let panel = makePanel()
        XCTAssertEqual(DialStore.shared.remoteSnapshot(appName: "Test").panels[0].controls.last?.kind,
                       .monitor(value: 1.0, lowerBound: nil, upperBound: nil, decimals: 2, unit: nil))
        panel.values.opacity = 0.25
        let monitor = DialStore.shared.panels.first { $0.id == panel.id }?.monitors.first
        XCTAssertEqual(monitor?.path, "live")
        XCTAssertEqual(monitor?.read() ?? -1, 0.5, accuracy: 0.0001)
    }

    func testNewControlKindsAndMessagesRoundTripThroughWireCodec() throws {
        let axis = DialKitVectorAxisSnapshot(label: "X", lowerBound: 0, upperBound: 1, step: 0.01, unit: "pt")
        let controls: [DialKitControlKind] = [
            .range(start: 1, end: 2, lowerBound: 0, upperBound: 3, step: 1, unit: "%"),
            .angle(value: 45, step: 1, unit: "°"),
            .vector(value: [1, 2], axes: [axis, axis], linked: true),
            .stepper(value: 3, lowerBound: 0, upperBound: 5, step: 1),
            .seed(value: 42, lowerBound: 0, upperBound: 99),
            .progress(value: 0.5, duration: 1, loops: true),
            .monitor(value: 1.5, lowerBound: 0, upperBound: 2, decimals: 1, unit: "s")
        ]
        for kind in controls {
            XCTAssertTrue(kind.isValid, "\(kind)")
            let data = try JSONEncoder().encode(kind)
            XCTAssertEqual(try JSONDecoder().decode(DialKitControlKind.self, from: data), kind)
        }
        let messages: [DialKitInspectorMessage] = [
            .resetControls(panelID: UUID(), paths: ["nested"], excluding: ["nested.tilt"]),
            .randomizeControls(panelID: UUID(), paths: nil, excluding: [])
        ]
        for message in messages {
            var buffer = try DialKitWireCodec.encode(message)
            XCTAssertEqual(try DialKitWireCodec.decodeAvailableMessages(from: &buffer, as: DialKitInspectorMessage.self), [message])
        }
    }

    func testLinkedVectorUpdatePreservesProportionsOrOffsetsFromZero() {
        XCTAssertEqual(DialVector(1, 2, 3).updating(axis: 0, to: 2, linked: true), DialVector(2, 4, 6))
        XCTAssertEqual(DialVector(0, 2, 3).updating(axis: 0, to: 1, linked: true), DialVector(1, 3, 4))
        XCTAssertEqual(DialVector(1, 2, 3).updating(axis: 1, to: 9, linked: false), DialVector(1, 9, 3))
    }
}
