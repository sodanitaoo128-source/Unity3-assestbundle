import Foundation

enum Converter {

    static func convert(
        source: URL,
        onProgress: @escaping (Double) -> Void
    ) throws -> URL {
        onProgress(0.05)
        let parsed = try BundleReader.read(source)
        onProgress(0.35)

        let rewritten = try BundleWriter.rewrite(parsed)
        onProgress(0.85)

        let outName = source.deletingPathExtension().lastPathComponent
            + "_ios." + source.pathExtension
        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(outName)

        try rewritten.write(to: outURL, options: .atomic)
        onProgress(1.0)
        return outURL
    }
}
