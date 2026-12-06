import UIKit

final class FeaturedViewController: UITableViewController {

    private var packages: [Package] = []
    private let refresh = UIRefreshControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(PackageCell.self, forCellReuseIdentifier: PackageCell.reuseID)
        refresh.addTarget(self, action: #selector(reload), for: .valueChanged)
        tableView.refreshControl = refresh
        reload()
    }

    @objc private func reload() {
        refresh.beginRefreshing()
        let installed = AptWrapper.shared.installedPackages()
        RepoManager.shared.fetchAllPackages { [weak self] fetched in
            guard let self else { return }
            self.packages = fetched.map { pkg in
                var p = pkg
                if let v = installed[p.identifier] {
                    p.isInstalled = true
                    p.installedVersion = v
                }
                return p
            }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            self.tableView.reloadData()
            self.refresh.endRefreshing()
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        packages.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PackageCell.reuseID, for: indexPath) as! PackageCell
        cell.configure(with: packages[indexPath.row])
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let detail = PackageDetailViewController(package: packages[indexPath.row])
        navigationController?.pushViewController(detail, animated: true)
    }
}
