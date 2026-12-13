import Foundation

struct FileNode: Identifiable, Equatable {
    let url: URL
    let children: [FileNode]?
    var id: URL { url }
    var name: String { url.lastPathComponent }
    var isDirectory: Bool { children != nil }
}

enum FileStoreError: LocalizedError {
    case invalidUTF8, externalChange, invalidName, unsupportedFile
    var errorDescription: String? {
        switch self {
        case .invalidUTF8: return "This file is not valid UTF-8. Plainleaf will not rewrite it."
        case .externalChange: return "The file changed or disappeared on disk. Reload it or save a copy to keep your edits."
        case .invalidName: return "Enter a valid file or folder name."
        case .unsupportedFile: return "Choose a Markdown file (.md, .markdown, .mdown or .mkd)."
        }
    }
}

enum FileStore {
    static let extensions: Set<String> = ["md", "markdown", "mdown", "mkd"]
    static func isMarkdown(_ url: URL) -> Bool { extensions.contains(url.pathExtension.lowercased()) }
    static func canonical(_ url: URL) -> URL { url.resolvingSymlinksInPath().standardizedFileURL }
    static func read(_ url: URL) throws -> (String, Data) {
        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) else { throw FileStoreError.invalidUTF8 }
        return (text, data)
    }
    static func save(_ text: String, to url: URL, expected: Data) throws -> Data {
        guard (try? Data(contentsOf: url)) == expected else { throw FileStoreError.externalChange }
        let bytes = Data(text.utf8)
        try bytes.write(to: url, options: .atomic)
        return bytes
    }
    static func tree(_ root: URL) throws -> [FileNode] {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isSymbolicLinkKey, .isPackageKey, .isRegularFileKey]
        let urls = try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])
        return urls.compactMap { url -> FileNode? in
            guard let values = try? url.resourceValues(forKeys: Set(keys)), values.isSymbolicLink != true else { return nil }
            if values.isDirectory == true, values.isPackage != true {
                return FileNode(url: url.standardizedFileURL, children: (try? tree(url)) ?? [])
            }
            if values.isRegularFile == true, isMarkdown(url) {
                return FileNode(url: url.standardizedFileURL, children: nil)
            }
            return nil
        }.sorted {
            if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
    static func child(named name: String, in directory: URL, markdown: Bool) throws -> URL {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != ".", trimmed != "..", !trimmed.contains("/"), !trimmed.contains("\u{0}") else {
            throw FileStoreError.invalidName
        }
        let url = directory.appendingPathComponent(trimmed)
        if markdown, !isMarkdown(url) { return url.appendingPathExtension("md") }
        return url
    }
    static func contains(_ parent: URL, _ child: URL) -> Bool {
        child.pathComponents.starts(with: parent.pathComponents)
    }
}
