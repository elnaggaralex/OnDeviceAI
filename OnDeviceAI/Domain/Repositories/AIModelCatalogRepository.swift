import Foundation

@MainActor
protocol AIModelCatalogRepository {
    func fetchModels() async throws -> [AIModelOption]
}

@MainActor
protocol AIModelAssetRepository {
    func installedRepositoryIDs() -> Set<String>
    func isDownloaded(repositoryID: String) -> Bool
    func languageModelBundleURL(repositoryID: String) -> URL?
    func audio8ModelDirectoryURL(repositoryID: String) -> URL?
    func imageToTextModelDirectories(repositoryID: String) -> ImageToTextModelDirectories?
    func miniCPMV46ModelDirectories(repositoryID: String) -> VisionLanguageModelDirectories?
    func speechRecognitionBundleURL(repositoryID: String) -> URL?
    func objectDetectionModelURL(repositoryID: String) -> URL?
    func imageSegmentationBundleURL(repositoryID: String) -> URL?
    func flux2IOSModelDirectoryURL(repositoryID: String) -> URL?
    func downloadSize(repositoryID: String) async throws -> Int64
    func download(
        repositoryID: String,
        displayName: String,
        progress: @escaping @MainActor @Sendable (Double?) -> Void
    ) async throws
}

@MainActor
protocol ModelDownloadRepository: AnyObject {
    var activeDownloads: [ModelDownloadStatus] { get }

    func isDownloaded(repositoryID: String) -> Bool
    func languageModelBundleURL(repositoryID: String) -> URL?
    func audio8ModelDirectoryURL(repositoryID: String) -> URL?
    func imageToTextModelDirectories(repositoryID: String) -> ImageToTextModelDirectories?
    func miniCPMV46ModelDirectories(repositoryID: String) -> VisionLanguageModelDirectories?
    func speechRecognitionBundleURL(repositoryID: String) -> URL?
    func objectDetectionModelURL(repositoryID: String) -> URL?
    func imageSegmentationBundleURL(repositoryID: String) -> URL?
    func flux2IOSModelDirectoryURL(repositoryID: String) -> URL?
    func download(for repositoryID: String) -> ModelDownloadStatus?
    func error(for repositoryID: String) -> String?
    func startDownload(for model: AIModelOption)
    func startDownload(repositoryID: String, displayName: String)

    #if DEBUG
    func downloadForPilot(repositoryID: String, displayName: String) async throws
    #endif
}
