#if DEBUG
import AVFAudio
import CoreGraphics
import CoreAIKit
import Foundation
import FoundationModels
import ImageIO
import UIKit

@MainActor
enum CoreAIModelPilot {
    private static let repositories = [
        "mlboydaisuke/qwen3.5-0.8B-CoreAI",
        "mlboydaisuke/GLM-OCR-CoreAI",
        "mlboydaisuke/MiniCPM-V-4.6-CoreAI",
        "coreai-community/Audio8-TTS-Preview-0.6b-CoreAI",
        FunASRNanoAdapter.repositoryID,
        "grabbou/yolos-tiny-CoreAI",
        "grabbou/EfficientSAM-Ti-CoreAI",
        "grabbou/FLUX.2-klein-4B-CoreAI"
    ]
    private static var imageURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("coreai-pilot-input.png")
    }

    private static var audioURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("coreai-pilot-audio.wav")
    }

    static func run(using viewModel: HomeViewModel) async {
        guard #available(iOS 27, *) else {
            print("PILOT ABORT unsupported iOS version")
            Darwin.exit(2)
        }

        print("PILOT BEGIN device=\(UIDevice.current.model) os=\(UIDevice.current.systemVersion)")

        var results: [(String, Bool, String)] = []
        var synthesizedSpeech: [Float] = []

        do {
            try makeImageFixture()
        } catch {
            print("PILOT ABORT fixture error: \(error.localizedDescription)")
            Darwin.exit(2)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-qwen") {
            await runModel(repositories[0], using: viewModel) {
                guard let bundleURL = viewModel.modelDownloadManager.languageModelBundleURL(repositoryID: repositories[0]) else {
                    throw PilotError.missingModelAssets
                }
                let chat = try await ChatSession(bundleAt: bundleURL)
                let response = try await chat.respond(to: "Reply with one short sentence describing your text generation ability.")
                guard !response.isEmpty else { throw PilotError.emptyOutput }
                return response
            }.append(to: &results)
            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-funasr") {
            await runModel(repositories[3], using: viewModel) {
                guard let directory = viewModel.modelDownloadManager.audio8ModelDirectoryURL(repositoryID: repositories[3]) else {
                    throw PilotError.missingModelAssets
                }
                synthesizedSpeech = try await viewModel.textToSpeechProvider.synthesize(
                    text: "This is a Core AI speech recognition test.",
                    modelDirectoryURL: directory
                )
                guard !synthesizedSpeech.isEmpty else { throw PilotError.emptyOutput }
                try writeAudio(synthesizedSpeech, to: audioURL)
                return "Created an English speech fixture with \(synthesizedSpeech.count) samples."
            }.append(to: &results)

            await runModel(repositories[4], using: viewModel) {
                guard let directory = viewModel.modelDownloadManager.speechRecognitionBundleURL(repositoryID: repositories[4]) else {
                    throw PilotError.missingModelAssets
                }
                return try await CoreAITaskProvider.transcribe(
                    audioURL: audioURL,
                    bundleURL: directory,
                    repositoryID: repositories[4]
                )
            }.append(to: &results)

            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-yolos") {
            do {
                try makeYolosFixture()
            } catch {
                print("PILOT ABORT fixture error: \(error.localizedDescription)")
                Darwin.exit(2)
            }
            await runModel(repositories[5], using: viewModel) {
                guard let modelURL = viewModel.modelDownloadManager.objectDetectionModelURL(repositoryID: repositories[5]) else {
                    throw PilotError.missingModelAssets
                }
                let output = try await CoreAITaskProvider.detectObjects(
                    imageURL: imageURL,
                    modelURL: modelURL,
                    repositoryID: repositories[5]
                )
                guard output != "No objects detected." else { throw PilotError.noObjectsDetected }
                return output
            }.append(to: &results)
            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-alternatives") {
            await runModel(repositories[0], using: viewModel) {
                guard let bundleURL = viewModel.modelDownloadManager.languageModelBundleURL(repositoryID: repositories[0]) else {
                    throw PilotError.missingModelAssets
                }
                let chat = try await ChatSession(bundleAt: bundleURL)
                let response = try await chat.respond(to: "Reply with one short sentence describing your text generation ability.")
                guard !response.isEmpty else { throw PilotError.emptyOutput }
                return response
            }.append(to: &results)

            do {
                try makeYolosFixture()
            } catch {
                print("PILOT ABORT fixture error: \(error.localizedDescription)")
                Darwin.exit(2)
            }
            await runModel(repositories[5], using: viewModel) {
                guard let modelURL = viewModel.modelDownloadManager.objectDetectionModelURL(repositoryID: repositories[5]) else {
                    throw PilotError.missingModelAssets
                }
                let output = try await CoreAITaskProvider.detectObjects(
                    imageURL: imageURL,
                    modelURL: modelURL,
                    repositoryID: repositories[5]
                )
                guard output != "No objects detected." else { throw PilotError.noObjectsDetected }
                return output
            }.append(to: &results)

            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-segmenter") {
            await runModel(repositories[6], using: viewModel) {
                guard let directory = viewModel.modelDownloadManager.imageSegmentationBundleURL(repositoryID: repositories[6]) else {
                    throw PilotError.missingModelAssets
                }
                return try await CoreAITaskProvider.segmentImage(imageURL: imageURL, bundleURL: directory)
            }.append(to: &results)
            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-flux") {
            await runModel(repositories[7], using: viewModel) {
                guard let directory = viewModel.modelDownloadManager.flux2IOSModelDirectoryURL(repositoryID: repositories[7]) else {
                    throw PilotError.missingModelAssets
                }
                let outputURL = try await viewModel.coreAIImageGenerationProvider.generate(
                    prompt: "A minimal studio photograph of a red apple on a white table",
                    modelDirectoryURL: directory
                )
                let attributes = try FileManager.default.attributesOfItem(atPath: outputURL.path)
                return "Generated image file (\(attributes[.size] ?? 0) bytes)."
            }.append(to: &results)
            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-glm-ocr") {
            await runModel(repositories[1], using: viewModel) {
                guard let directories = viewModel.modelDownloadManager.imageToTextModelDirectories(
                    repositoryID: repositories[1]
                ) else {
                    throw PilotError.missingModelAssets
                }
                return try await GLMOCRProvider().recognize(
                    imageURL: imageURL,
                    visionDirectoryURL: directories.vision,
                    decoderDirectoryURL: directories.decoder
                )
            }.append(to: &results)
            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        if ProcessInfo.processInfo.arguments.contains("--coreai-model-pilot-minicpm") {
            await runModel(repositories[2], using: viewModel) {
                guard let directories = viewModel.modelDownloadManager.miniCPMV46ModelDirectories(
                    repositoryID: repositories[2]
                ) else {
                    throw PilotError.missingModelAssets
                }
                return try await MiniCPMV46Provider().respond(
                    imageURL: imageURL,
                    prompt: "Describe this image and read any text in it.",
                    modelDirectories: directories
                )
            }.append(to: &results)
            print("PILOT SUMMARY \(results.filter(\.1).count)/\(results.count) passed")
            for (repositoryID, didPass, detail) in results {
                print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
            }
            print("PILOT END")
            Darwin.exit(results.allSatisfy(\.1) ? 0 : 1)
        }

        await runModel(repositories[0], using: viewModel) {
            guard let bundleURL = viewModel.modelDownloadManager.languageModelBundleURL(repositoryID: repositories[0]) else {
                throw PilotError.missingModelAssets
            }
            let chat = try await ChatSession(bundleAt: bundleURL)
            let response = try await chat.respond(to: "Reply with one short sentence describing your text generation ability.")
            guard !response.isEmpty else { throw PilotError.emptyOutput }
            return response
        }.append(to: &results)

        await runModel(repositories[1], using: viewModel) {
            guard let directories = viewModel.modelDownloadManager.imageToTextModelDirectories(
                repositoryID: repositories[1]
            ) else {
                throw PilotError.missingModelAssets
            }
            return try await GLMOCRProvider().recognize(
                imageURL: imageURL,
                visionDirectoryURL: directories.vision,
                decoderDirectoryURL: directories.decoder
            )
        }.append(to: &results)

        await runModel(repositories[2], using: viewModel) {
            guard let directories = viewModel.modelDownloadManager.miniCPMV46ModelDirectories(
                repositoryID: repositories[2]
            ) else {
                throw PilotError.missingModelAssets
            }
            return try await MiniCPMV46Provider().respond(
                imageURL: imageURL,
                prompt: "Describe this image and read any text in it.",
                modelDirectories: directories
            )
        }.append(to: &results)

        await runModel(repositories[3], using: viewModel) {
            guard let directory = viewModel.modelDownloadManager.audio8ModelDirectoryURL(repositoryID: repositories[3]) else {
                throw PilotError.missingModelAssets
            }
            synthesizedSpeech = try await viewModel.textToSpeechProvider.synthesize(
                text: "This is a Core AI speech test.",
                modelDirectoryURL: directory
            )
            guard !synthesizedSpeech.isEmpty else { throw PilotError.emptyOutput }
            try writeAudio(synthesizedSpeech, to: audioURL)
            return "Generated \(synthesizedSpeech.count) audio samples."
        }.append(to: &results)

        await runModel(repositories[4], using: viewModel) {
            guard !synthesizedSpeech.isEmpty,
                  let directory = viewModel.modelDownloadManager.speechRecognitionBundleURL(repositoryID: repositories[4]) else {
                throw PilotError.missingModelAssets
            }
            return try await CoreAITaskProvider.transcribe(
                audioURL: audioURL,
                bundleURL: directory,
                repositoryID: repositories[4]
            )
        }.append(to: &results)

        do {
            try makeYolosFixture()
        } catch {
            print("PILOT ABORT fixture error: \(error.localizedDescription)")
            Darwin.exit(2)
        }
        await runModel(repositories[5], using: viewModel) {
            guard let modelURL = viewModel.modelDownloadManager.objectDetectionModelURL(repositoryID: repositories[5]) else {
                throw PilotError.missingModelAssets
            }
            let output = try await CoreAITaskProvider.detectObjects(
                imageURL: imageURL,
                modelURL: modelURL,
                repositoryID: repositories[5]
            )
            guard output != "No objects detected." else { throw PilotError.noObjectsDetected }
            return output
        }.append(to: &results)

        await runModel(repositories[6], using: viewModel) {
            guard let directory = viewModel.modelDownloadManager.imageSegmentationBundleURL(repositoryID: repositories[6]) else {
                throw PilotError.missingModelAssets
            }
            return try await CoreAITaskProvider.segmentImage(imageURL: imageURL, bundleURL: directory)
        }.append(to: &results)

        await runModel(repositories[7], using: viewModel) {
            guard let directory = viewModel.modelDownloadManager.flux2IOSModelDirectoryURL(repositoryID: repositories[7]) else {
                throw PilotError.missingModelAssets
            }
            let outputURL = try await viewModel.coreAIImageGenerationProvider.generate(
                prompt: "A minimal studio photograph of a red apple on a white table",
                modelDirectoryURL: directory
            )
            let attributes = try FileManager.default.attributesOfItem(atPath: outputURL.path)
            return "Generated image file (\(attributes[.size] ?? 0) bytes)."
        }.append(to: &results)

        let passed = results.filter(\.1).count
        print("PILOT SUMMARY \(passed)/\(results.count) passed")
        for (repositoryID, didPass, detail) in results {
            print("PILOT RESULT \(didPass ? "PASS" : "FAIL") \(repositoryID) — \(detail)")
        }
        print("PILOT END")
        Darwin.exit(passed == results.count ? 0 : 1)
    }

    private static func runModel(
        _ repositoryID: String,
        using viewModel: HomeViewModel,
        operation: () async throws -> String
    ) async -> PilotResult {
        let displayName = repositoryID.split(separator: "/").last.map(String.init) ?? repositoryID
        let start = Date()
        print("PILOT MODEL START \(repositoryID)")
        do {
            try await viewModel.modelDownloadManager.downloadForPilot(
                repositoryID: repositoryID,
                displayName: displayName
            )
            let output = try await operation()
            let detail = "\(String(format: "%.1f", Date().timeIntervalSince(start)))s; \(output.prefix(220))"
            print("PILOT MODEL PASS \(repositoryID) — \(detail)")
            return PilotResult(repositoryID: repositoryID, passed: true, detail: detail)
        } catch {
            let detail = error.localizedDescription
            print("PILOT MODEL FAIL \(repositoryID) — \(detail)")
            return PilotResult(repositoryID: repositoryID, passed: false, detail: detail)
        }
    }

    private static func runLanguageModel(repositoryID: String, viewModel: HomeViewModel) async throws -> String {
        guard let bundleURL = viewModel.modelDownloadManager.languageModelBundleURL(repositoryID: repositoryID) else {
            throw PilotError.missingModelAssets
        }
        defer { viewModel.textProcessingProvider.finishCustomModelRun() }
        let stream = try await viewModel.textProcessingProvider.streamResponse(
            to: "Reply with a short greeting and name the model task you can perform.",
            languageModelBundleURL: bundleURL
        )
        var response = ""
        for try await snapshot in stream {
            response = snapshot.content.response ?? response
        }
        guard !response.isEmpty else { throw PilotError.emptyOutput }
        return response
    }

    private static func makeImageFixture() throws {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1024, height: 1024))
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
            UIColor.systemGreen.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 312, y: 160, width: 400, height: 400))
            UIColor.black.setStroke()
            context.cgContext.setLineWidth(12)
            context.cgContext.stroke(CGRect(x: 80, y: 690, width: 864, height: 180))
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 74),
                .foregroundColor: UIColor.black
            ]
            ("CORE AI TEST").draw(at: CGPoint(x: 140, y: 740), withAttributes: attributes)
        }
        guard let cgImage = image.cgImage,
              let destination = CGImageDestinationCreateWithURL(imageURL as CFURL, "public.png" as CFString, 1, nil) else {
            throw PilotError.fixtureCreationFailed
        }
        CGImageDestinationAddImage(destination, cgImage, nil)
        guard CGImageDestinationFinalize(destination) else { throw PilotError.fixtureCreationFailed }
    }

    private static func makeYolosFixture() throws {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 640, height: 640))
        let image = renderer.image { context in
            UIColor(red: 0.78, green: 0.88, blue: 0.94, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 640, height: 640))
            UIColor(red: 0.48, green: 0.57, blue: 0.45, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 500, width: 640, height: 140))
            UIColor.darkGray.setFill()
            context.fill(CGRect(x: 304, y: 365, width: 32, height: 230))

            let center = CGPoint(x: 320, y: 240)
            let radius: CGFloat = 185
            let sign = UIBezierPath()
            for index in 0..<8 {
                let angle = CGFloat(index) * .pi / 4 - .pi / 8
                let point = CGPoint(
                    x: center.x + cos(angle) * radius,
                    y: center.y + sin(angle) * radius
                )
                if index == 0 { sign.move(to: point) } else { sign.addLine(to: point) }
            }
            sign.close()
            UIColor(red: 0.82, green: 0.08, blue: 0.10, alpha: 1).setFill()
            sign.fill()
            UIColor.white.setStroke()
            sign.lineWidth = 14
            sign.stroke()

            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 76),
                .foregroundColor: UIColor.white
            ]
            ("STOP" as NSString).draw(
                in: CGRect(x: 160, y: 205, width: 320, height: 100),
                withAttributes: attributes
            )
        }
        guard let cgImage = image.cgImage,
              let destination = CGImageDestinationCreateWithURL(imageURL as CFURL, "public.png" as CFString, 1, nil) else {
            throw PilotError.fixtureCreationFailed
        }
        CGImageDestinationAddImage(destination, cgImage, nil)
        guard CGImageDestinationFinalize(destination) else { throw PilotError.fixtureCreationFailed }
    }

    private static func writeAudio(_ samples: [Float], to url: URL) throws {
        let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 44_100, channels: 1, interleaved: false)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
        buffer.frameLength = buffer.frameCapacity
        samples.withUnsafeBufferPointer { source in
            guard let sourceAddress = source.baseAddress, let destination = buffer.floatChannelData?[0] else { return }
            destination.update(from: sourceAddress, count: samples.count)
        }
        let audioFile = try AVAudioFile(
            forWriting: url,
            settings: format.settings,
            commonFormat: .pcmFormatFloat32,
            interleaved: false
        )
        try audioFile.write(from: buffer)
    }
}

private struct PilotResult {
    let repositoryID: String
    let passed: Bool
    let detail: String

    var tuple: (String, Bool, String) { (repositoryID, passed, detail) }
}

private extension PilotResult {
    func append(to results: inout [(String, Bool, String)]) {
        results.append(tuple)
    }
}

private enum PilotError: LocalizedError {
    case emptyOutput
    case missingModelAssets
    case fixtureCreationFailed
    case noObjectsDetected

    var errorDescription: String? {
        switch self {
        case .emptyOutput: "The model returned no output."
        case .missingModelAssets: "The downloaded model is missing an asset required by its runner."
        case .fixtureCreationFailed: "The smoke-test image could not be created."
        case .noObjectsDetected: "YOLOS returned no detections for the stop-sign fixture."
        }
    }
}
#endif
