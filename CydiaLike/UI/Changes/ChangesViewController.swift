import UIKit

final class ChangesViewController: UITableViewController, QueueManagerDelegate {

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        QueueManager.shared.delegate = self
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Confirm", style: .done, target: self, action: #selector(confirmTapped)
        )
        updateConfirmButton()
    }

    func queueDidChange(_ queue: [QueueAction]) {
        tableView.reloadData()
        updateConfirmButton()
    }

    private func updateConfirmButton() {
        navigationItem.rightBarButtonItem?.isEnabled = !QueueManager.shared.actions.isEmpty
    }

    @objc private func confirmTapped() {
        let console = ConsoleLogViewController()
        navigationController?.pushViewController(console, animated: true)
        console.startCommit()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        QueueManager.shared.actions.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let action = QueueManager.shared.actions[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = action.package.name
        config.secondaryText = action.label
        cell.contentConfiguration = config
        return cell
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        QueueManager.shared.remove(forIdentifier: QueueManager.shared.actions[indexPath.row].package.identifier)
    }
}

/// Simple scrolling text view that streams apt/dpkg output while a commit runs,
/// mirroring Cydia/Sileo's "console" screen.
final class ConsoleLogViewController: UIViewController {

    private let textView = UITextView()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Installing…"
        view.backgroundColor = .black
        textView.backgroundColor = .black
        textView.textColor = .green
        textView.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.isEditable = false
        textView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(textView)
        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            textView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            textView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            textView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    func startCommit() {
        QueueManager.shared.commit(onLog: { [weak self] line in
            DispatchQueue.main.async {
                self?.textView.text += line + "\n"
                self?.scrollToBottom()
            }
        }, completion: { [weak self] success in
            self?.title = success ? "Done" : "Failed"
        })
    }

    private func scrollToBottom() {
        let range = NSRange(location: (textView.text as NSString).length, length: 0)
        textView.scrollRangeToVisible(range)
    }
}
