import Foundation

enum PostTrace: Int, CaseIterable {
    case paint, tree, look, node, label, placed, attachments, spoilers, image, resolved, backgrounds, blocks, drawn, figures, row, replay, record, quotes

    struct Record {
        var count = 0
        var total: UInt64 = 0
        var largest: UInt64 = 0
        var work = 0
    }

    private static var current = -1
    private static var frames = Array(repeating: Array(repeating: Record(), count: allCases.count), count: 240)

    static func begin(_ frame: Int) {
        current = frame
        if frame == frames.count {
            for (n, frame) in frames.enumerated() {
                print("post", n, allCases.map { stage in
                    let record = frame[stage.rawValue]
                    return "\(stage)=\(record.count),\(record.total / 1000),\(record.largest / 1000),\(record.work)"
                }.joined(separator: " "))
            }
        }
    }

    func record(_ start: UInt64, work: Int = 0) {
        guard Self.frames.indices.contains(Self.current) else { return }
        let cost = ThreadClock.now &- start
        let tick = Self.current
        Self.frames[tick][rawValue].count += 1
        Self.frames[tick][rawValue].total += cost
        Self.frames[tick][rawValue].largest = max(Self.frames[tick][rawValue].largest, cost)
        Self.frames[tick][rawValue].work += work
    }
}
