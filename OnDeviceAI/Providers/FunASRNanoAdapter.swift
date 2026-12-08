import CoreAIKit
import Foundation

/// Loads the paired decoder and audio encoder exported for Fun-ASR-Nano-2512.
enum FunASRNanoAdapter {
    static let repositoryID = "mlboydaisuke/Fun-ASR-Nano-2512-CoreAI"
    static let decoderPath = "gpu-pipelined/funasr_nano_2512_decode_int8lin_n63_s1"
    static let encoderPath = "gpu-pipelined/funasr_nano_audio_encoder_fp16w32_l500"

    static func transcribe(audioURL: URL, modelDirectoryURL: URL) async throws -> String {
        let decoderURL = modelDirectoryURL.appending(path: decoderPath, directoryHint: .isDirectory)
        let encoderURL = modelDirectoryURL.appending(path: encoderPath, directoryHint: .isDirectory)
        let model = try await KitFunASRModel(
            decoderBundleAt: decoderURL,
            encoderModelAt: encoderURL
        )
        let samples = try AudioFile.pcm16kMono(audioURL)
        return try await model.transcribe(samples: samples).text
    }
}
