import SwiftUI

struct AboutView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Diktat").font(.title.bold())
            Text("Verze \(version)").foregroundStyle(.secondary)
            Text("Rozpoznávání řeči: NVIDIA Parakeet (CC BY 4.0) přes FluidAudio (Apache-2.0)")
            Link("Model Parakeet (CC BY 4.0)", destination: URL(string: "https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3")!)
            Link("FluidAudio (Apache-2.0)", destination: URL(string: "https://github.com/FluidInference/FluidAudio")!)
            Link("Diktat (MIT)", destination: URL(string: "https://github.com/Stratkoss/diktat")!)
            Text("Diktat běží celý na tomhle Macu: zvuk ani text nikam neposílá.")
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 440, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
