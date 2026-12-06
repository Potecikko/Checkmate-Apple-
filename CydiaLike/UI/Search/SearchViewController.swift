import UIKit

final class SearchViewController: UITableViewController, UISearchResultsUpdating {

    private var allPackages: [Package] = []
    private var filtered: [Package] = []
    private let searchController = UISearchController(searchResultsController: nil)

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(PackageCell.self, forCellReuseIdentifier: PackageCell.reuseID)

        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search packages"
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true

        RepoManager.shared.fetchAllPackages { [weak self] packages in
            self?.allPackages = packages
        }
    }

    func updateSearchResults(for searchController: UISearchController) {
        let query = searchController.searchBar.text?.lowercased() ?? ""
        filtered = query.isEmpty ? [] : allPackages.filter {
            $0.name.lowercased().contains(query) || $0.identifier.lowercased().contains(query)
        }
        tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filtered.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PackageCell.reuseID, for: indexPath) as! PackageCell
        cell.configure(with: filtered[indexPath.row])
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        navigationController?.pushViewController(PackageDetailViewController(package: filtered[indexPath.row]), animated: true)
    }
}
