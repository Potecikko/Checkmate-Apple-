import Foundation
#if canImport(Compression)
import Compression
#endif

struct Repo: Hashable, Codable {
    var baseURL: URL          // e.g. https://repo.example.com/
    var name: String?
    var isEnabled: Bool = true

    var packagesFileURL: URL { baseURL.appendingPathComponent("Packages.bz2") }
    var packagesFileURLPlain: URL { baseURL.appendingPathComponent("Packages") }
    var releaseFileURL: URL { baseURL.appendingPathComponent("Release") }
}

/// Owns the list of repos the user has added, persists them, and knows how
/// to fetch + parse each repo's package index.
final class RepoManager {
    static let shared = RepoManager()

    private let defaultsKey = "repo.list.v1"
    private(set) var repos: [Repo] = []

    private init() {
        load()
        if repos.isEmpty {
            // A couple of well-known, long-running community repos as a
            // sensible starting point. Users can remove/replace these.
            repos = [
                Repo(baseURL: URL(string: "https://repo.chariz.com/")!, name: "Chariz"),
                Repo(baseURL: URL(string: "https://havoc.app/")!, name: "Havoc")
            ]
            save()
        }
    }

    func add(_ repo: Repo) {
        guard !repos.contains(where: { $0.baseURL == repo.baseURL }) else { return }
        repos.append(repo)
        save()
    }

    func remove(_ repo: Repo) {
        repos.removeAll { $0.baseURL == repo.baseURL }
        save()
    }

    func setEnabled(_ repo: Repo, enabled: Bool) {
        if let i = repos.firstIndex(where: { $0.baseURL == repo.baseURL }) {
            repos[i].isEnabled = enabled
            save()
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let decoded = try? JSONDecoder().decode([Repo].self, from: data) else { return }
        repos = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(repos) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }

    /// Downloads and parses every enabled repo's package list.
    /// Completion is called once on the main thread with the merged list.
    func fetchAllPackages(completion: @escaping ([Package]) -> Void) {
        let active = repos.filter { $0.isEnabled }
        guard !active.isEmpty else { completion([]); return }

        var results: [Package] = []
        let group = DispatchGroup()
        let lock = NSLock()

        for repo in active {
            group.enter()
            fetchPackages(for: repo) { packages in
                lock.lock()
                results.append(contentsOf: packages)
                lock.unlock()
                group.leave()
            }
        }

        group.notify(queue: .main) {
            completion(results)
        }
    }

    /// Tries the plain "Packages" file first (simplest, no decompression),
    /// then falls back to "Packages.bz2" if the server only hosts that.
    func fetchPackages(for repo: Repo, completion: @escaping ([Package]) -> Void) {
        let task = URLSession.shared.dataTask(with: repo.packagesFileURLPlain) { data, response, _ in
            if let data, let http = response as? HTTPURLResponse, http.statusCode == 200,
               let text = String(data: data, encoding: .utf8) {
                completion(Self.parseStanzas(text, repoURL: repo.baseURL))
                return
            }
            // Fall back to the compressed variant.
            self.fetchCompressedPackages(for: repo, completion: completion)
        }
        task.resume()
    }

    private func fetchCompressedPackages(for repo: Repo, completion: @escaping ([Package]) -> Void) {
        let task = URLSession.shared.dataTask(with: repo.packagesFileURL) { data, response, _ in
            guard let data,
                  let decompressed = Self.decompressBzip2(data),
                  let text = String(data: decompressed, encoding: .utf8) else {
                DispatchQueue.main.async { completion([]) }
                return
            }
            let packages = Self.parseStanzas(text, repoURL: repo.baseURL)
            DispatchQueue.main.async { completion(packages) }
        }
        task.resume()
    }

    private static func parseStanzas(_ text: String, repoURL: URL) -> [Package] {
        text.components(separatedBy: "\n\n")
            .compactMap { Package.parse(stanza: $0, repoURL: repoURL) }
    }

    /// bz2 decompression isn't exposed by Apple's Compression framework, so a
    /// real build should link a small libbz2 wrapper (several permissively
    /// licensed Swift/ObjC wrappers exist) and swap in that call here.
    private static func decompressBzip2(_ data: Data) -> Data? {
        return nil
    }
}
