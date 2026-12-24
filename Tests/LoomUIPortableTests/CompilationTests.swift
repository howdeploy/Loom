import XCTest
@testable import LoomTools
@_spi(LoomTools) @testable import LoomUI

final class CompilationTests: XCTestCase {
    func testOnlyTheEditorChecksForAnimatedLayout() throws {
        let source = """
        state shift = 0
        state rows = []
        List { for row in rows key row { Text(row) } }
            .margin(leading: shift, trailing: 30 - shift).animation()
        """
        let previous = LoomCompilation.lastWarnings
        defer { LoomCompilation.lastWarnings = previous }
        func compile() throws {
            _ = try LoomCompilation.inProcess(source, prelude: nil, libraries: nil, trust: .app, modules: nil, sourceID: nil, moduleParseCache: nil, shaderError: { _ in nil })
        }
        try compile()
        XCTAssertTrue(LoomCompilation.lastWarnings.isEmpty)
        let (_, warnings) = try LoomCompilation.capturingWarnings { try compile() }
        XCTAssertEqual(warnings.count, 1)
        XCTAssertTrue(warnings.first?.message.contains(".offset(x: shift)") == true)
        try compile()
        XCTAssertTrue(LoomCompilation.lastWarnings.isEmpty)
    }

    func testFailureDescriptionAndMayImportModules() {
        XCTAssertEqual(LoomCompilation.Failure(message: "boom").description, "boom")
        XCTAssertEqual(LoomCompilation.Failure(message: "bad", line: 3, column: 7).description, "3:7: bad")
        XCTAssertTrue(LoomCompilation.mayImportModules("import \"other.loom\""))
        XCTAssertFalse(LoomCompilation.mayImportModules("Text(\"hello\")"))
    }

    func testCapturingWarningsIsolatesThreadLocalCapture() {
        let (value, captured) = LoomCompilation.capturingWarnings {
            LoomCompilation.lastWarnings = [LoomCompilation.Failure(message: "warn", line: 1, column: 2, transient: true)]
            return 42
        }
        XCTAssertEqual(value, 42)
        XCTAssertEqual(captured.count, 1)
        XCTAssertEqual(captured[0].message, "warn")
        XCTAssertTrue(captured[0].transient)
    }
}
