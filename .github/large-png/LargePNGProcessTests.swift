import Foundation
import ImageDecodeXPC
import IsolatedProcess
import PlatformServices
import XCTest

final class LargePNGProcessTests: XCTestCase {
    func testActualClient() throws {
        let environment = ProcessInfo.processInfo.environment
        let fixtures = URL(fileURLWithPath: try XCTUnwrap(environment["FIXTURES"]))
        let current = environment["VERSION"] == "after"
        let programs = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
        let backend = ProcessIsolatedBackend(directory: programs)
        let service = Platform.headless(isolatedHelpers: backend).isolatedService(.imageDecode)
        let client = ImageDecodeClient(cachesResults: false) { service }
        func read(_ data: Data, probe: Bool = false) -> ImageDecodeOutcome {
            let done = expectation(description: "query")
            var result = ImageDecodeOutcome.unavailable
            let task = client.decodeWithStatus(data, options: ImageDecodeOptions(maxPixelSize: 1200, probeOnly: probe), timeout: 6) {
                result = $0
                done.fulfill()
            }
            wait(for: [done], timeout: 18)
            return withExtendedLifetime(task) { result }
        }
        let expected: [[UInt8]] = [[255, 0, 0, 255], [0, 128, 0, 128], [0, 0, 255, 255], [96, 96, 96, 96]]
        for (width, height, w, h) in [(1080, 12000, 108, 1200), (6000, 4000, 1200, 800), (1200, 30000, 48, 1200), (8192, 6144, 1200, 900)] {
            let key = "\(width)x\(height)"
            let data = try Data(contentsOf: fixtures.appendingPathComponent(key + ".png"))
            let probe = try XCTUnwrap(read(data, probe: true).result)
            XCTAssertEqual(probe.originalSize, CGSize(width: width, height: height))
            XCTAssertEqual(probe.typeIdentifier, "public.png")
            XCTAssertNil(probe.raster)
            let start = ProcessInfo.processInfo.systemUptime
            let answer = read(data)
            let elapsed = Int((ProcessInfo.processInfo.systemUptime - start) * 1000)
            if !current {
                guard case .terminalFailure = answer else { return XCTFail("Expected an unsupported picture on the original decoder for \(key)") }
                print("original \(key) probe OK, no pixels")
                continue
            }
            let result = try XCTUnwrap(answer.result, key)
            let raster = try XCTUnwrap(result.raster)
            XCTAssertEqual(result.originalSize, probe.originalSize)
            XCTAssertEqual([raster.width, raster.height], [w, h])
            let rgba = try XCTUnwrap(raster.pixels).premultipliedRGBA
            var corners: [[UInt8]] = []
            for (x, y) in [(1, 1), (3, 1), (1, 3), (3, 3)] {
                let index = rgba.startIndex + (raster.height * y / 4 * raster.width + raster.width * x / 4) * 4
                corners.append(Array(rgba[index ..< index + 4]))
            }
            XCTAssertEqual(corners, expected)
            print("candidate \(key) -> \(raster.width)x\(raster.height), \(elapsed) ms, \(corners)")
            let cut = Data(data.prefix(data.count / 2))
            guard case .terminalFailure = read(cut) else { return XCTFail("Expected refusal for truncated \(key)") }
            XCTAssertFalse(client.isPayloadPoisoned(cut))
            XCTAssertNotNil(read(PictureSample.png).result?.raster)
        }
    }
}
