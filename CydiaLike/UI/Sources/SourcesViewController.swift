import UIKit

final class SourcesViewController: UITableViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add, target: self, action: #selector(addTapped)
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        tableView.reloadData()
    }

    @objc private func addTapped() {
        let alert = UIAlertController(title: "Add Source", message: "Enter the repo's base URL", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "https://repo.example.com/"; $0.keyboardType = .URL }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Add", style: .default) { [weak self] _ in
            guard var text = alert.textFields?.first?.text, !text.isEmpty else { return }
            if !text.hasSuffix("/") { text += "/" }
            guard let url = URL(string: text) else { return }
            RepoManager.shared.add(Repo(baseURL: url, name: url.host))
            self?.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        RepoManager.shared.repos.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let repo = RepoManager.shared.repos[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = repo.name ?? repo.baseURL.host
        config.secondaryText = repo.baseURL.absoluteString
        cell.contentConfiguration = config
        cell.accessoryType = repo.isEnabled ? .checkmark : .none
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let repo = RepoManager.shared.repos[indexPath.row]
        RepoManager.shared.setEnabled(repo, enabled: !repo.isEnabled)
        tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let repo = RepoManager.shared.repos[indexPath.row]
        RepoManager.shared.remove(repo)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }
}
