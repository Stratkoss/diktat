import Accelerate
import AVFoundation
import CoreAudio
import FluidAudio
import os

enum RecorderError: LocalizedError {
    case noInput, deviceNotSelectable(OSStatus)

    var errorDescription: String? {
        switch self {
        case .noInput: "Není k dispozici žádný mikrofon."
        case .deviceNotSelectable(let status): "Vybraný mikrofon nejde použít (\(status))."
        }
    }
}

/// Microphone capture. A fresh engine per recording, fully torn down in `stop()`, so the mic is on only while recording.
final class Recorder {
    // shortcut: tvrdý strop 5 min, zvednout až s dlouhým diktováním
    static let maxDuration: TimeInterval = 5 * 60

    private var engine: AVAudioEngine?
    private var sampleRate: Double = 16_000
    /// Channel 0 at the hardware rate; converted once in `stop()` so the resampler sees one continuous signal.
    private let captured = OSAllocatedUnfairLock(initialState: [Float]())
    /// RMS of the latest buffer, for the on-screen level meter.
    private let latestLevel = OSAllocatedUnfairLock(initialState: Float(0))
    var level: Float { latestLevel.withLock { $0 } }

    func start(deviceUID: String?) throws {
        _ = try? stop()
        let engine = AVAudioEngine()
        let input = engine.inputNode
        if let deviceUID, var device = Self.deviceID(forUID: deviceUID), let unit = input.audioUnit {
            let status = AudioUnitSetProperty(
                unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0,
                &device, UInt32(MemoryLayout<AudioDeviceID>.size))
            guard status == noErr else { throw RecorderError.deviceNotSelectable(status) }
        }
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw RecorderError.noInput }
        sampleRate = format.sampleRate
        let limit = Int(Self.maxDuration * format.sampleRate)
        captured.withLock { $0 = [] }
        latestLevel.withLock { $0 = 0 }
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [captured, latestLevel] buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            var rms: Float = 0
            vDSP_rmsqv(channel, 1, &rms, vDSP_Length(buffer.frameLength))
            let level = rms
            latestLevel.withLock { $0 = level }
            let chunk = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
            captured.withLock { if $0.count < limit { $0.append(contentsOf: chunk.prefix(limit - $0.count)) } }
        }
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            throw error
        }
        self.engine = engine
    }

    /// Returns 16 kHz mono samples (empty when nothing was recorded). The engine is torn down even when conversion throws.
    func stop() throws -> [Float] {
        guard let engine else { return [] }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        self.engine = nil
        let samples = captured.withLock { all in defer { all = [] }; return all }
        return try AudioConverter().resample(samples, from: sampleRate)
    }

    /// Unknown UID (device unplugged) → nil, so the system default microphone is used.
    private static func deviceID(forUID uid: String) -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var cfUID = uid as CFString
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = withUnsafeMutablePointer(to: &cfUID) { qualifier in
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject), &address,
                UInt32(MemoryLayout<CFString>.size), qualifier, &size, &device)
        }
        return status == noErr && device != kAudioObjectUnknown ? device : nil
    }
}
