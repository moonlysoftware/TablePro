import Foundation

// Moonly addition (not from TablePro), standing in for SwiftPM's resource accessor: that one looks for the
// bundle at the app's root, where codesign refuses it. The Makefile copies Queries into
// Contents/Resources/TableProGrammars.bundle; tests and `swift run` read them from the source tree.
extension Bundle {
    static let module: Bundle = {
        if let url = Bundle.main.url(forResource: "TableProGrammars", withExtension: "bundle"), let bundle = Bundle(url: url) {
            return bundle
        }
        return Bundle(path: URL(fileURLWithPath: #filePath).deletingLastPathComponent().path)!
    }()
}
