struct FetchAIModelCatalog {
    private let repository: any AIModelCatalogRepository

    init(repository: any AIModelCatalogRepository) {
        self.repository = repository
    }

    func execute() async throws -> [AIModelOption] {
        try await repository.fetchModels()
    }
}
