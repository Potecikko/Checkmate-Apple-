import UIKit

final class InstalledViewController: UITableViewController {

    private var packages: [Package] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(PackageCell.self, forCellReuseIdentifier: PackageCell.reuseID)
        reload()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    private func reload() {
        let installedMap = AptWrapper.shared.installedPackages()
        // Build lightweight Package stand-ins for anything dpkg reports that
        // we don't have repo metadata for (common for base-system packages).
        packages = installedMap.map { identifier, version in
            Package(
                identifier: identifier, name: identifier, version: version,
                section: nil, description: nil, author: nil, maintainer: nil,
                depends: [], conflicts: [], iconURL: nil, depictionURL: nil,
                downloadPath: nil, size: nil, repoURL: nil,
                isInstalled: true, installedVersion: version
            )
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        packages.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PackageCell.reuseID, for: indexPath) as! PackageCell
        cell.configure(with: packages[indexPath.row])
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        navigationController?.pushViewController(PackageDetailViewController(package: packages[indexPath.row]), animated: true)
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        QueueManager.shared.add(.remove(packages[indexPath.row]))
        let alert = UIAlertController(title: "Queued for removal",
                                       message: "Go to the Changes tab to confirm.",
                                       preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
