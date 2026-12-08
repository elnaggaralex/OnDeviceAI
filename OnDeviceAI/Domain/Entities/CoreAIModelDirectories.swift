import Foundation

struct ImageToTextModelDirectories {
    let vision: URL
    let decoder: URL
    let assets: URL?
    let tokenizer: URL?

    init(vision: URL, decoder: URL, assets: URL? = nil, tokenizer: URL? = nil) {
        self.vision = vision
        self.decoder = decoder
        self.assets = assets
        self.tokenizer = tokenizer
    }
}

struct VisionLanguageModelDirectories {
    let vision: URL
    let decoder: URL
}
