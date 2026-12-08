@MainActor
struct AppCompositionRoot {
    let modelDownloadRepository: any ModelDownloadRepository
    let fetchAIModelCatalog: FetchAIModelCatalog
    let getModelDownloadSize: GetModelDownloadSize
    let startModelDownload: StartModelDownload

    init(
        modelDownloadRepository: (any ModelDownloadRepository)? = nil,
        modelAssetRepository: (any AIModelAssetRepository)? = nil,
        modelCatalogRepository: (any AIModelCatalogRepository)? = nil
    ) {
        let modelAssetRepository = modelAssetRepository ?? HuggingFaceModelDownloader()
        let modelCatalogRepository = modelCatalogRepository ?? HuggingFaceModelCatalogRepository()
        let downloadRepository = modelDownloadRepository
            ?? ModelDownloadManager(downloader: modelAssetRepository)
        self.modelDownloadRepository = downloadRepository
        fetchAIModelCatalog = FetchAIModelCatalog(repository: modelCatalogRepository)
        getModelDownloadSize = GetModelDownloadSize(repository: modelAssetRepository)
        startModelDownload = StartModelDownload(repository: downloadRepository)
    }

    func makeHomeViewModel() -> HomeViewModel {
        HomeViewModel(modelDownloads: modelDownloadRepository)
    }
}
