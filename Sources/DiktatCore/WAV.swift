import Foundation

/// Mono 16-bit PCM WAV s 44B hlavičkou; vzorky mimo ±1 se oříznou.
public func wavData(samples: [Float], sampleRate: Int = 16_000) -> Data {
    var d = Data(capacity: 44 + samples.count * 2)
    func u32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { d.append(contentsOf: $0) } }
    func u16(_ v: Int) { withUnsafeBytes(of: UInt16(v).littleEndian) { d.append(contentsOf: $0) } }
    let dataSize = samples.count * 2
    d.append(contentsOf: "RIFF".utf8); u32(36 + dataSize)
    d.append(contentsOf: "WAVE".utf8)
    d.append(contentsOf: "fmt ".utf8); u32(16); u16(1); u16(1)
    u32(sampleRate); u32(sampleRate * 2); u16(2); u16(16)
    d.append(contentsOf: "data".utf8); u32(dataSize)
    for s in samples {
        withUnsafeBytes(of: Int16(max(-1, min(1, s)) * 32767).littleEndian) { d.append(contentsOf: $0) }
    }
    return d
}
