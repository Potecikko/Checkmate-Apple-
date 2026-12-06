import Foundation

/// A single Debian-style package entry, as found in a repo's Packages file
/// or in dpkg's local status file.
struct Package: Hashable, Identifiable {
    var id: String { identifier }

    let identifier: String          // "Package" field, e.g. com.ex.tweak
    var name: String                // "Name" field (falls back to identifier)
    var version: String
    var section: String?
    var description: String?
    var author: String?
    var maintainer: String?
    var depends: [String]
    var conflicts: [String]
    var iconURL: URL?
    var depictionURL: URL?
    var downloadPath: String?       // "Filename" field, relative to repo base
    var size: Int?
    var repoURL: URL?               // which repo this came from

    var isInstalled: Bool = false
    var installedVersion: String? = nil

    var hasUpdate: Bool {
        guard let installedVersion else { return false }
        return DebianVersion.compare(version, installedVersion) == .orderedDescending
    }

    /// Parses one "stanza" of a Debian control-format file into a Package.
    /// Stanzas are separated by blank lines; fields are "Key: Value" with
    /// possible continuation lines starting with whitespace.
    static func parse(stanza: String, repoURL: URL?) -> Package? {
        var fields: [String: String] = [:]
        var currentKey: String?

        for rawLine in stanza.components(separatedBy: "\n") {
            if rawLine.first == " " || rawLine.first == "\t" {
                // continuation of the previous field (common for Description)
                if let key = currentKey {
                    fields[key, default: ""] += "\n" + rawLine.trimmingCharacters(in: .whitespaces)
                }
                continue
            }
            guard let colonIndex = rawLine.firstIndex(of: ":") else { continue }
            let key = String(rawLine[rawLine.startIndex..<colonIndex]).trimmingCharacters(in: .whitespaces)
            let value = String(rawLine[rawLine.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)
            fields[key] = value
            currentKey = key
        }

        guard let identifier = fields["Package"], let version = fields["Version"] else {
            return nil
        }

        func url(_ key: String) -> URL? {
            guard let s = fields[key] else { return nil }
            return URL(string: s)
        }

        func list(_ key: String) -> [String] {
            guard let s = fields[key] else { return [] }
            return s.components(separatedBy: ",").map {
                $0.trimmingCharacters(in: .whitespaces)
            }.filter { !$0.isEmpty }
        }

        return Package(
            identifier: identifier,
            name: fields["Name"] ?? identifier,
            version: version,
            section: fields["Section"],
            description: fields["Description"],
            author: fields["Author"],
            maintainer: fields["Maintainer"],
            depends: list("Depends"),
            conflicts: list("Conflicts"),
            iconURL: url("Icon"),
            depictionURL: url("Depiction") ?? url("SileoDepiction"),
            downloadPath: fields["Filename"],
            size: fields["Size"].flatMap { Int($0) },
            repoURL: repoURL
        )
    }
}

/// Minimal Debian version-string comparator (epoch:upstream-revision).
/// Good enough to decide "is there an update", not a full implementation
/// of dpkg's comparison algorithm.
enum DebianVersion {
    static func compare(_ a: String, _ b: String) -> ComparisonResult {
        let pa = split(a)
        let pb = split(b)
        for (x, y) in zip(pa, pb) {
            if x == y { continue }
            return x.localizedStandardCompare(y)
        }
        if pa.count == pb.count { return .orderedSame }
        return pa.count > pb.count ? .orderedDescending : .orderedAscending
    }

    private static func split(_ v: String) -> [String] {
        v.components(separatedBy: CharacterSet(charactersIn: ".-:~"))
    }
}
