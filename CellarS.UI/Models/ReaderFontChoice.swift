import Foundation

enum ReaderFontChoice: String, CaseIterable, Identifiable, Codable {
    case system
    case openDyslexic
    case serif
    case rounded
    case monospaced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .openDyslexic: return "OpenDyslexic"
        case .serif: return "Serif"
        case .rounded: return "Rounded"
        case .monospaced: return "Monospaced"
        }
    }
}
