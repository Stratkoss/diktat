import Testing
import Foundation
@testable import DiktatCore

@Test func wavHeaderAndSamples() {
    let d = wavData(samples: [0, 1, -1, 2], sampleRate: 16_000)
    #expect(d.count == 44 + 8)
    #expect(String(decoding: d[0..<4], as: UTF8.self) == "RIFF")
    #expect(String(decoding: d[8..<12], as: UTF8.self) == "WAVE")
    #expect(Array(d[44..<52]) == [0x00, 0x00, 0xFF, 0x7F, 0x01, 0x80, 0xFF, 0x7F])
    #expect(d[24..<28].withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) } == 16_000)
}
