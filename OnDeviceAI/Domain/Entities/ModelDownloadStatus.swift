import Foundation

struct ModelDownloadStatus: Identifiable {
    let repositoryID: String
    let displayName: String
    var phase: Phase
    var progress: Double?

    var id: String { repositoryID }

    enum Phase: Equatable {
        case preparing
        case downloading
    }
}

