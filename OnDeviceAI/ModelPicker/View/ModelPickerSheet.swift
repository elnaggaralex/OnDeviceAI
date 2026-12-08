import SwiftUI

struct ModelPickerSheet: View {
    private let onDone: (String, AIModelCategory, String) -> Void
    private let downloadRepository: any ModelDownloadRepository
    private let fetchAIModelCatalog: FetchAIModelCatalog
    private let getModelDownloadSize: GetModelDownloadSize
    private let startModelDownload: StartModelDownload
    @State private var viewModel: ModelPickerViewModel
    @Environment(\.dismiss) private var dismiss

    init(
        selectedModel: String,
        downloadRepository: any ModelDownloadRepository,
        fetchAIModelCatalog: FetchAIModelCatalog,
        getModelDownloadSize: GetModelDownloadSize,
        startModelDownload: StartModelDownload,
        onDone: @escaping (String, AIModelCategory, String) -> Void
    ) {
        self.onDone = onDone
        self.downloadRepository = downloadRepository
        self.fetchAIModelCatalog = fetchAIModelCatalog
        self.getModelDownloadSize = getModelDownloadSize
        self.startModelDownload = startModelDownload
        _viewModel = State(
            initialValue: ModelPickerViewModel(
                selectedModel: selectedModel,
                downloadRepository: downloadRepository,
                fetchAIModelCatalog: fetchAIModelCatalog,
                getModelDownloadSize: getModelDownloadSize,
                startModelDownload: startModelDownload
            )
        )
    }

    private var queryBinding: Binding<String> {
        Binding(get: { viewModel.query }, set: { viewModel.search(for: $0) })
    }

    private var filterBinding: Binding<ModelPickerFilter> {
        Binding(get: { viewModel.selectedFilter }, set: { viewModel.selectFilter($0) })
    }

    var body: some View {
        VStack(spacing: 0) {
            ModelPickerHeaderView {
                let selectedModel = viewModel.models.first { $0.repositoryID == viewModel.selectedModel }
                onDone(viewModel.selectedModel, selectedModel?.category ?? .other, selectedModel?.task ?? "")
                dismiss()
            }

            ModelSearchField(query: queryBinding)
                .padding(.top, 16)

            ModelFilterBar(selection: filterBinding)

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 12) {
                    if viewModel.isLoading && viewModel.filteredModels.isEmpty {
                        ProgressView("Loading Core AI Community models…")
                            .tint(Colors.blue)
                            .padding(.top, 32)
                    }

                    if let errorMessage = viewModel.errorMessage, viewModel.models.isEmpty {
                        ContentUnavailableView {
                            Label("Couldn't Load Models", systemImage: "wifi.exclamationmark")
                        } description: {
                            Text(errorMessage)
                        } actions: {
                            Button("Try Again") {
                                Task { await viewModel.loadModels() }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(.top, 24)
                    }

                    ForEach(viewModel.filteredModels) { model in
                        let download = downloadRepository.download(for: model.repositoryID)
                        ModelOptionCard(
                            model: model,
                            isSelected: viewModel.selectedModel == model.repositoryID,
                            isDownloaded: downloadRepository.isDownloaded(repositoryID: model.repositoryID),
                            downloadSize: viewModel.downloadSize(for: model),
                            isDownloadSizeUnavailable: viewModel.downloadSizeUnavailable(for: model),
                            isDownloading: download != nil,
                            downloadProgress: download?.progress,
                            downloadError: downloadRepository.error(for: model.repositoryID),
                            onSelect: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                                    viewModel.selectModel(model)
                                }
                            },
                            onDownload: { viewModel.download(model) }
                        )
                        .task(id: model.repositoryID) {
                            await viewModel.loadDownloadSize(for: model)
                        }
                    }

                    if !viewModel.isLoading, viewModel.errorMessage == nil, viewModel.filteredModels.isEmpty {
                        ContentUnavailableView.search(text: viewModel.query)
                            .padding(.top, 32)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 18)
            }

        }
        .background(Colors.page.ignoresSafeArea())
        .preferredColorScheme(.light)
        .task {
            await viewModel.loadModels()
        }
    }
}
