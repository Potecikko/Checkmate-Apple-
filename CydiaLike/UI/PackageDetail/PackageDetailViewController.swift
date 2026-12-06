import UIKit

final class PackageDetailViewController: UIViewController {

    private let package: Package
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let actionButton = UIButton(type: .system)

    init(package: Package) {
        self.package = package
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = package.name

        let nameLabel = UILabel()
        nameLabel.text = package.name
        nameLabel.font = .boldSystemFont(ofSize: 22)

        let idLabel = UILabel()
        idLabel.text = "\(package.identifier) · \(package.version)"
        idLabel.font = .systemFont(ofSize: 13)
        idLabel.textColor = .secondaryLabel

        let descLabel = UILabel()
        descLabel.text = package.description ?? "No description provided."
        descLabel.numberOfLines = 0
        descLabel.font = .systemFont(ofSize: 15)

        configureActionButton()

        stack.axis = .vertical
        stack.spacing = 12
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        [nameLabel, idLabel, descLabel, actionButton].forEach { stack.addArrangedSubview($0) }

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -40)
        ])
    }

    private func configureActionButton() {
        actionButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        actionButton.backgroundColor = .systemBlue
        actionButton.setTitleColor(.white, for: .normal)
        actionButton.layer.cornerRadius = 10
        actionButton.contentEdgeInsets = UIEdgeInsets(top: 10, left: 20, bottom: 10, right: 20)

        if package.isInstalled {
            if package.hasUpdate {
                actionButton.setTitle("Upgrade", for: .normal)
                actionButton.addTarget(self, action: #selector(upgradeTapped), for: .touchUpInside)
            } else {
                actionButton.setTitle("Remove", for: .normal)
                actionButton.backgroundColor = .systemRed
                actionButton.addTarget(self, action: #selector(removeTapped), for: .touchUpInside)
            }
        } else {
            actionButton.setTitle("Install", for: .normal)
            actionButton.addTarget(self, action: #selector(installTapped), for: .touchUpInside)
        }
    }

    @objc private func installTapped() {
        QueueManager.shared.add(.install(package))
        confirmQueued()
    }

    @objc private func removeTapped() {
        QueueManager.shared.add(.remove(package))
        confirmQueued()
    }

    @objc private func upgradeTapped() {
        QueueManager.shared.add(.upgrade(package))
        confirmQueued()
    }

    private func confirmQueued() {
        let alert = UIAlertController(
            title: "Queued",
            message: "\(package.name) added to the Changes tab.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
