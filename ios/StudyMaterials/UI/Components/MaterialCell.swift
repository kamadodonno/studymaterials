import UIKit

class MaterialCell: UITableViewCell {
    private let card = CustomCardView()
    private let iconContainer = UIView()
    private let iconLabel = UILabel()
    private let titleLabel = UILabel()
    private let fileDetailsLabel = UILabel()
    private let badgeLabel = UILabel()
    private let actionButton = UIButton(type: .system)
    
    var onActionTapped: (() -> Void)?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        
        setupViews()
    }
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    
    private func setupViews() {
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)
        
        iconContainer.layer.cornerRadius = 10
        iconContainer.backgroundColor = Theme.primaryContainer
        iconContainer.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(iconContainer)
        
        iconLabel.textColor = Theme.onPrimaryContainer
        iconLabel.font = UIFont.systemFont(ofSize: 11, weight: .black)
        iconLabel.textAlignment = .center
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.addSubview(iconLabel)
        
        titleLabel.textColor = Theme.textPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        titleLabel.numberOfLines = 2
        
        fileDetailsLabel.textColor = Theme.textSecondary
        fileDetailsLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        fileDetailsLabel.numberOfLines = 1
        
        badgeLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        
        let infoStack = UIStackView(arrangedSubviews: [titleLabel, fileDetailsLabel, badgeLabel])
        infoStack.axis = .vertical
        infoStack.spacing = 3
        infoStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(infoStack)
        
        actionButton.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        actionButton.layer.cornerRadius = 8
        actionButton.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
        actionButton.translatesAutoresizingMaskIntoConstraints = false
        actionButton.addTarget(self, action: #selector(handleActionTap), for: .touchUpInside)
        card.addSubview(actionButton)
        
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            
            iconContainer.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            iconContainer.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            iconContainer.widthAnchor.constraint(equalToConstant: 44),
            iconContainer.heightAnchor.constraint(equalToConstant: 44),
            
            iconLabel.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),
            
            infoStack.leadingAnchor.constraint(equalTo: iconContainer.trailingAnchor, constant: 12),
            infoStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            infoStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12),
            infoStack.trailingAnchor.constraint(equalTo: actionButton.leadingAnchor, constant: -8),
            
            actionButton.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            actionButton.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            actionButton.heightAnchor.constraint(equalToConstant: 32)
        ])
    }
    
    @objc private func handleActionTap() {
        onActionTapped?()
    }
    
    func configure(material: Material, isDownloaded: Bool) {
        let ext = material.fileType.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        iconLabel.text = ext.isEmpty ? "DOC" : ext
        
        if ext == "PDF" {
            iconContainer.backgroundColor = UIColor(red: 0.35, green: 0.12, blue: 0.12, alpha: 1.0)
            iconLabel.textColor = UIColor(red: 0.98, green: 0.45, blue: 0.45, alpha: 1.0)
        } else if ext.contains("PPT") {
            iconContainer.backgroundColor = UIColor(red: 0.35, green: 0.22, blue: 0.10, alpha: 1.0)
            iconLabel.textColor = UIColor(red: 0.98, green: 0.65, blue: 0.35, alpha: 1.0)
        } else {
            iconContainer.backgroundColor = Theme.primaryContainer
            iconLabel.textColor = Theme.onPrimaryContainer
        }
        
        titleLabel.text = material.title.isEmpty ? material.fileName : material.title
        
        let sizeStr = formatFileSize(material.fileSize)
        fileDetailsLabel.text = "\(material.fileName) • \(sizeStr)"
        
        if isDownloaded {
            badgeLabel.text = "✓ Available Offline • Tap to Open"
            badgeLabel.textColor = UIColor(red: 0.25, green: 0.88, blue: 0.55, alpha: 1.0)
            actionButton.setTitle("Open", for: .normal)
            actionButton.setTitleColor(UIColor(red: 0.25, green: 0.88, blue: 0.55, alpha: 1.0), for: .normal)
            actionButton.backgroundColor = UIColor(red: 0.08, green: 0.22, blue: 0.14, alpha: 1.0)
            actionButton.layer.borderWidth = 1
            actionButton.layer.borderColor = UIColor(red: 0.25, green: 0.88, blue: 0.55, alpha: 0.4).cgColor
        } else {
            badgeLabel.text = "☁️ Available • Tap to Download"
            badgeLabel.textColor = Theme.primary
            actionButton.setTitle("Get", for: .normal)
            actionButton.setTitleColor(.black, for: .normal)
            actionButton.backgroundColor = Theme.primary
            actionButton.layer.borderWidth = 0
        }
    }
    
    private func formatFileSize(_ bytes: Int64) -> String {
        if bytes <= 0 { return "" }
        if bytes < 1024 { return "\(bytes) B" }
        let kb = Double(bytes) / 1024.0
        if kb < 1024 { return String(format: "%.1f KB", kb) }
        let mb = kb / 1024.0
        return String(format: "%.1f MB", mb)
    }
}
