@MainActor
struct StartModelDownload {
    private let repository: any ModelDownloadRepository

    init(repository: any ModelDownloadRepository) {
        self.repository = repository
    }

    func execute(for model: AIModelOption) {
        repository.startDownload(for: model)
    }
}
