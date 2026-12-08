struct GetModelDownloadSize {
    private let repository: any AIModelAssetRepository

    init(repository: any AIModelAssetRepository) {
        self.repository = repository
    }

    func execute(repositoryID: String) async throws -> Int64 {
        try await repository.downloadSize(repositoryID: repositoryID)
    }
}
