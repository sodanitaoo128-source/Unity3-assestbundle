import Foundation

struct ConversionJob: Identifiable {
    let id = UUID()
    let sourceURL: URL
    var status: Status = .pending
    var progress: Double = 0
    var outputURL: URL?
    var error: String?

    enum Status: String {
        case pending, running, done, failed
    }
}
