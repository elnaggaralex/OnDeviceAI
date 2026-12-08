# OnDeviceAI

OnDeviceAI is an iOS app for exploring and running Apple Core AI models locally. It provides an Apple Intelligence mode and a custom-model mode. The custom-model picker reads model metadata from Hugging Face, filters repositories for Core AI model bundles, avoids duplicate model entries, and downloads selected assets on demand. Inference uses task-specific Swift providers over Core AI and the CoreAIKit utilities.

> The picker is limited to the eight current first-release models listed below. Each has an inference path in the app and a recorded on-device run.

## Requirements

- iOS 27 or later, on a compatible iPhone or iPad. Core AI APIs used by the app require the iOS 27 SDK/runtime.
- Xcode with the iOS 27 SDK and an Apple Silicon device for physical-device inference.
- Network access for the first catalog load and model download. Inference uses the downloaded model on device.
- Free device storage for the selected model. Some bundles are multiple gigabytes; the picker shows the estimated download size before downloading.

## Architecture

The app is split into presentation, application, domain, and data layers. Presentation code handles SwiftUI state and interaction. Application use cases express catalog loading, download sizing, and starting downloads. Domain owns model entities and repository contracts. Data implements those contracts for Hugging Face and local model assets. `AppCompositionRoot` is the composition root that wires the concrete data repositories into the app.

In the model catalog and download flow, dependencies point inward: presentation calls application use cases and repository contracts, while data implementations conform to domain contracts. The composition root selects the concrete implementations.

```mermaid
flowchart TB
    VIEW[SwiftUI views and view models] --> USECASE[Application use cases]
    USECASE --> PORTS[Domain repository contracts]
    DATA[Hugging Face catalog and model storage] -. implements .-> PORTS
    ROOT[AppCompositionRoot] --> VIEW
    ROOT --> USECASE
    ROOT --> DATA
```

The catalog and model assets come from Hugging Face. Inference adapters still route the selected task to Core AI or CoreAIKit; this refactor establishes explicit boundaries for the model catalog and download flow.

```mermaid
flowchart LR
    HF[Hugging Face model catalog] --> CAT[Catalog filter and deduplication]
    CAT --> PICK[Model picker]
    PICK --> DL[On-demand model downloader]
    DL --> LOCAL[Local Core AI bundles]
    USER[Prompt and attachments] --> VM[HomeViewModel]
    LOCAL --> VM
    VM --> ROUTE{Task adapter}
    ROUTE --> LLM[Text generation]
    ROUTE --> VLM[Vision language]
    ROUTE --> OCR[OCR]
    ROUTE --> AUDIO[Speech and audio]
    ROUTE --> VISION[Detection and segmentation]
    ROUTE --> DIFF[Image generation]
    LLM --> CORE[Core AI / CoreAIKit on device]
    VLM --> CORE
    OCR --> CORE
    AUDIO --> CORE
    VISION --> CORE
    DIFF --> CORE
    CORE --> RESULT[Raw model result in the app]
```

The user-facing model flow is:

```mermaid
sequenceDiagram
    actor User
    participant App as OnDeviceAI
    participant HF as Hugging Face
    participant Store as Device storage
    participant CoreAI as Core AI runtime
    User->>App: Open custom model picker
    App->>HF: Fetch publisher catalogs and model metadata
    HF-->>App: Repository IDs, tasks, tags, bundle files
    User->>App: Select model and request download
    App->>HF: Download selected model files
    HF-->>App: Model bundle files
    App->>Store: Verify and save local model manifest
    User->>App: Enter prompt and attach task input
    App->>CoreAI: Run the matching inference adapter
    CoreAI-->>App: Model output
    App-->>User: Show result and elapsed time
```

### Main code areas

| Area | Responsibility |
| --- | --- |
| `OnDeviceAI/Home/` | Main screen, prompt and attachments, model selection, execution state, and result display. |
| `OnDeviceAI/Domain/` | Model entities and repository contracts, independent of SwiftUI and Hugging Face APIs. |
| `OnDeviceAI/Domain/UseCases/` | Catalog fetch, download-size lookup, and download-start use cases. |
| `OnDeviceAI/App/AppCompositionRoot.swift` | Injects repository implementations and creates the home view model. |
| `OnDeviceAI/Data/Repositories/HuggingFaceModelCatalogRepository.swift` | Hugging Face catalog queries, Core AI/iOS bundle filtering, task labels, and duplicate preference. |
| `OnDeviceAI/Data/Remote/HuggingFaceModelDownloader.swift` | Hugging Face downloads, local manifests, and installed-bundle discovery. |
| `OnDeviceAI/Application/Services/ModelDownloadManager.swift` | Download lifecycle and observable progress for presentation. |
| `OnDeviceAI/Providers/` | Task adapters for text, OCR, MiniCPM-V, speech, image tasks, and FLUX.2. |
| `OnDeviceAI/Testing/CoreAIModelPilot.swift` | Debug-only device pilot that downloads and exercises a set of representative models. |

## Implemented inference adapters

These are the task adapters used by the current first-release models.

| Task | Current app path | Models/family constraints |
| --- | --- | --- |
| Text generation | Core AI language-model bundle and tokenizer | `mlboydaisuke/qwen3.5-0.8B-CoreAI` using the iOS b2 bundle and CoreAIKit chat runtime. |
| Image-to-text / OCR | OCR provider | `mlboydaisuke/GLM-OCR-CoreAI`. |
| Image-text-to-text | MiniCPM-V 4.6 provider | `mlboydaisuke/MiniCPM-V-4.6-CoreAI`. |
| Text-to-speech | Audio8 provider | `coreai-community/Audio8-TTS-Preview-0.6b-CoreAI`. |
| Speech recognition | Fun-ASR-Nano adapter | `mlboydaisuke/Fun-ASR-Nano-2512-CoreAI`. |
| Object detection | Core AI ObjectDetector | `grabbou/yolos-tiny-CoreAI`. |
| Image segmentation | Core AI ImageSegmenter | `grabbou/EfficientSAM-Ti-CoreAI`. |
| Text-to-image | FLUX.2 diffusion pipeline | `grabbou/FLUX.2-klein-4B-CoreAI`, using its iOS diffusion bundles. |

## First release model set

The picker currently contains these eight repositories:

| Task | First release model |
| --- | --- |
| Text generation | [`mlboydaisuke/qwen3.5-0.8B-CoreAI`](https://huggingface.co/mlboydaisuke/qwen3.5-0.8B-CoreAI) |
| OCR | [`mlboydaisuke/GLM-OCR-CoreAI`](https://huggingface.co/mlboydaisuke/GLM-OCR-CoreAI) |
| Image understanding | [`mlboydaisuke/MiniCPM-V-4.6-CoreAI`](https://huggingface.co/mlboydaisuke/MiniCPM-V-4.6-CoreAI) |
| Text-to-speech | [`coreai-community/Audio8-TTS-Preview-0.6b-CoreAI`](https://huggingface.co/coreai-community/Audio8-TTS-Preview-0.6b-CoreAI) |
| Speech recognition | [`mlboydaisuke/Fun-ASR-Nano-2512-CoreAI`](https://huggingface.co/mlboydaisuke/Fun-ASR-Nano-2512-CoreAI) |
| Object detection | [`grabbou/yolos-tiny-CoreAI`](https://huggingface.co/grabbou/yolos-tiny-CoreAI) |
| Image segmentation | [`grabbou/EfficientSAM-Ti-CoreAI`](https://huggingface.co/grabbou/EfficientSAM-Ti-CoreAI) |
| Text-to-image | [`grabbou/FLUX.2-klein-4B-CoreAI`](https://huggingface.co/grabbou/FLUX.2-klein-4B-CoreAI) |

## On-device test record

Device inference checks on the connected **iPad Pro 11-inch (4th generation), iPadOS 27.0.1**:

| Model | Result | What was exercised |
| --- | --- | --- |
| [`mlboydaisuke/qwen3.5-0.8B-CoreAI`](https://huggingface.co/mlboydaisuke/qwen3.5-0.8B-CoreAI) | **Passed** (453.0 s including first download) | Generated a non-empty response using the iOS b2 bundle and CoreAIKit chat runtime. |
| [`mlboydaisuke/GLM-OCR-CoreAI`](https://huggingface.co/mlboydaisuke/GLM-OCR-CoreAI) | **Passed** (15.2 s) | OCR ran on a generated image fixture and returned text. Output contains repeated special tokens, so this confirms inference only, not OCR quality. |
| [`mlboydaisuke/MiniCPM-V-4.6-CoreAI`](https://huggingface.co/mlboydaisuke/MiniCPM-V-4.6-CoreAI) | **Passed** (10.0 s) | Described the generated image fixture and read its “CORE AI TEST” text. |
| [`coreai-community/Audio8-TTS-Preview-0.6b-CoreAI`](https://huggingface.co/coreai-community/Audio8-TTS-Preview-0.6b-CoreAI) | **Passed** (9.5 s) | Generated 106,496 audio samples. |
| [`mlboydaisuke/Fun-ASR-Nano-2512-CoreAI`](https://huggingface.co/mlboydaisuke/Fun-ASR-Nano-2512-CoreAI) | **Passed** (4.7 s with the model cached) | Transcribed Audio8 speech as “This is a core AI speech test.” The first download and run took 506.1 s. |
| [`grabbou/yolos-tiny-CoreAI`](https://huggingface.co/grabbou/yolos-tiny-CoreAI) | **Passed** (15.4 s including first download) | Core AI returned a `stop sign` detection at 99% confidence on the pilot fixture. |
| [`grabbou/EfficientSAM-Ti-CoreAI`](https://huggingface.co/grabbou/EfficientSAM-Ti-CoreAI) | **Passed** (1.5 s) | Segmentation returned one object mask for the generated image fixture. |
| [`grabbou/FLUX.2-klein-4B-CoreAI`](https://huggingface.co/grabbou/FLUX.2-klein-4B-CoreAI) | **Passed** (28.0 s) | Generated a 235,735-byte image file from the pilot prompt. |

**Result: all eight current models returned inference results on this iPad.**

### Manual testing steps

1. Open `OnDeviceAI.xcodeproj` in Xcode, select the **OnDeviceAI** scheme, and choose a connected iPhone or iPad running iOS 27 or later. Resolve Swift packages if Xcode asks.
2. Build and run the app on the device. On first launch, select **Custom Model**, then tap **Switch** to open the model picker.
3. Search for the repository/model name. Confirm the publisher and task, check the shown download size, and tap the download control. Keep the app open until the download finishes.
4. Select the downloaded model in the picker and tap **Done**.
5. Provide the input for the task: attach one image for OCR, image understanding, object detection, or segmentation; attach one audio file for speech recognition; use no attachment for text generation, text-to-speech, or FLUX.2 image generation. Enter a short prompt when the task uses one.
6. Tap **Run Agent**. Wait for the result card to show **Completed**, then inspect the output. A completed status means the inference path returned a result; evaluate content quality separately against the input.

A first run can take longer while the Core AI runtime prepares a model. Downloads can be large; MiniCPM-V 4.6 was about 1.94 GB in the recorded run. Do not treat the picker label or successful download alone as an inference test.

### Debug pilot from Xcode

For the pilot harness, open **Product → Scheme → Edit Scheme → Run → Arguments Passed On Launch** and add one of these arguments:

- `--coreai-model-pilot` runs all eight current first-release models in order and may stop at a fatal Core AI compiler abort.
- `--coreai-model-pilot-qwen` runs only Qwen 3.5 0.8B text generation.
- `--coreai-model-pilot-yolos` downloads and runs YOLOS-tiny object detection.
- `--coreai-model-pilot-glm-ocr` runs only GLM-OCR using a generated image fixture.
- `--coreai-model-pilot-minicpm` runs only MiniCPM-V 4.6 using a generated image fixture.
- `--coreai-model-pilot-funasr` runs Audio8 plus Fun-ASR-Nano using generated speech.
- `--coreai-model-pilot-segmenter` runs EfficientSAM-Ti using a generated image.
- `--coreai-model-pilot-flux` runs FLUX.2 Klein using a fixed prompt.
- `--coreai-model-pilot-first-release` also runs the current eight-model first-release set.

The pilot uses generated image and speech fixtures. It tests inference through each model's app adapter. Pilot output is printed to the Xcode debug console with `PILOT RESULT` lines.

## Model data and licenses

Models are downloaded from their Hugging Face repositories into the app's local application-support storage. The app records a local manifest to verify completed downloads. Model weights and licenses belong to their respective publishers; review the license linked on each Hugging Face model card before use or redistribution. The model catalog does not redistribute weights with this source code.
