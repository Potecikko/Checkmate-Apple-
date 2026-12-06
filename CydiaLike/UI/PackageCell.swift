import UIKit

final class PackageCell: UITableViewCell {
    static let reuseID = "PackageCell"

    private let iconView = UIImageView()
    private let nameLabel = UILabel()
    private let versionLabel = UILabel()
    private var iconTask: URLSessionDataTask?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: .subtitle, reuseIdentifier: reuseIdentifier)

        iconView.layer.cornerRadius = 10
        iconView.clipsToBounds = true
        iconView.contentMode = .scaleAspectFit
        iconView.backgroundColor = .secondarySystemBackground
        iconView.translatesAutoresizingMaskIntoConstraints = false

        nameLabel.font = .systemFont(ofSize: 16, weight: .medium)
        versionLabel.font = .systemFont(ofSize: 13)
        versionLabel.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [nameLabel, versionLabel])
        stack.axis = .vertical
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(iconView)
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            iconView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44),

            stack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 64)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func prepareForReuse() {
        super.prepareForReuse()
        iconTask?.cancel()
        iconView.image = UIImage(systemName: "shippingbox")
    }

    func configure(with package: Package) {
        nameLabel.text = package.name
        versionLabel.text = package.hasUpdate
            ? "\(package.installedVersion ?? "") → \(package.version)"
            : package.version
        iconView.image = UIImage(systemName: "shippingbox")

        guard let url = package.iconURL else { return }
        iconTask = URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data, let image = UIImage(data: data) else { return }
            DispatchQueue.main.async { self?.iconView.image = image }
        }
        iconTask?.resume()
    }
}
