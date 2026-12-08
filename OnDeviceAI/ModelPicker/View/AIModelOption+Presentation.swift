extension AIModelOption {
    var pickerIconName: String {
        switch category {
        case .text: "text.alignleft"
        case .vision: "viewfinder"
        case .audio: "waveform"
        case .other: "cpu"
        }
    }
}
