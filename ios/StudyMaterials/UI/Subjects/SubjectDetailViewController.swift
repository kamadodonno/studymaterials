import UIKit

struct SubjectPartition {
    let id: String
    let title: String
    let subtitle: String?
    let isGeneralNotes: Bool
    let materials: [Material]
}

class SubjectDetailViewController: UIViewController, UITableViewDelegate, UITableViewDataSource, UIDocumentInteractionControllerDelegate {

    private let subject: Subject
    private var allModules: [Module] = []
    private var allMaterials: [Material] = []
    
    // Filter State
    private var selectedTabKey: String = "ALL" // "ALL", "GENERAL", or module.id
    private var partitions: [SubjectPartition] = []
    
    // UI Elements
    private let tabsScrollView = UIScrollView()
    private let tabsStackView = UIStackView()
    private let tableView = UITableView(frame: .zero, style: .grouped)
    private let emptyView = UIView()
    private let emptyLabel = UILabel()
    private let loadingIndicator = UIActivityIndicatorView(style: .whiteLarge)
    private var docController: UIDocumentInteractionController?
    
    init(subject: Subject) {
        self.subject = subject
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = subject.name
        
        setupTabsBar()
        setupTableView()
        setupEmptyView()
        setupLoadingIndicator()
        loadSubjectContent()
    }
    
    // MARK: - Setup Top Module Tabs Bar
    private func setupTabsBar() {
        tabsScrollView.showsHorizontalScrollIndicator = false
        tabsScrollView.backgroundColor = Theme.background
        tabsScrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tabsScrollView)
        
        tabsStackView.axis = .horizontal
        tabsStackView.spacing = 8
        tabsStackView.alignment = .center
        tabsStackView.translatesAutoresizingMaskIntoConstraints = false
        tabsScrollView.addSubview(tabsStackView)
        
        NSLayoutConstraint.activate([
            tabsScrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tabsScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tabsScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tabsScrollView.heightAnchor.constraint(equalToConstant: 52),
            
            tabsStackView.topAnchor.constraint(equalTo: tabsScrollView.topAnchor, constant: 6),
            tabsStackView.bottomAnchor.constraint(equalTo: tabsScrollView.bottomAnchor, constant: -6),
            tabsStackView.leadingAnchor.constraint(equalTo: tabsScrollView.leadingAnchor, constant: 16),
            tabsStackView.trailingAnchor.constraint(equalTo: tabsScrollView.trailingAnchor, constant: -16),
            tabsStackView.heightAnchor.constraint(equalToConstant: 40)
        ])
    }
    
    // MARK: - Setup Table View
    private func setupTableView() {
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .none
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(MaterialCell.self, forCellReuseIdentifier: "MaterialCell")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: tabsScrollView.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    private func setupEmptyView() {
        emptyView.translatesAutoresizingMaskIntoConstraints = false
        emptyView.isHidden = true
        view.addSubview(emptyView)
        
        emptyLabel.text = "No study files or modules available yet."
        emptyLabel.textColor = Theme.textSecondary
        emptyLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyView.addSubview(emptyLabel)
        
        NSLayoutConstraint.activate([
            emptyView.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            emptyView.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            emptyView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            
            emptyLabel.topAnchor.constraint(equalTo: emptyView.topAnchor),
            emptyLabel.bottomAnchor.constraint(equalTo: emptyView.bottomAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: emptyView.leadingAnchor),
            emptyLabel.trailingAnchor.constraint(equalTo: emptyView.trailingAnchor)
        ])
    }
    
    private func setupLoadingIndicator() {
        loadingIndicator.color = Theme.primary
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadingIndicator)
        
        NSLayoutConstraint.activate([
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    // MARK: - Data Loading (Cache-First + Live Firestore Sync)
    private func loadSubjectContent() {
        loadingIndicator.startAnimating()
        let userSection = SessionManager.shared.currentUser?.section ?? ""
        
        // 1. Fetch modules (cached modules appear immediately offline)
        FirebaseService.shared.fetchModules(subjectId: subject.id) { [weak self] modules in
            guard let self = self else { return }
            self.allModules = modules
            self.rebuildPartitionsAndTabs()
        }
        
        // 2. Fetch materials (cached materials appear immediately offline)
        FirebaseService.shared.fetchMaterials(subjectId: subject.id, section: userSection) { [weak self] materials in
            guard let self = self else { return }
            self.loadingIndicator.stopAnimating()
            self.allMaterials = materials
            self.rebuildPartitionsAndTabs()
        }
    }
    
    // MARK: - Partitions & Tabs Builder
    private func rebuildPartitionsAndTabs() {
        // Build Tabs UI
        renderTabs()
        
        // Build Partitions List based on selectedTabKey
        let generalMats = allMaterials.filter { $0.isDirectSubjectFile }
        var list: [SubjectPartition] = []
        
        if selectedTabKey == "ALL" {
            // Include General / Practice Notes if available
            if !generalMats.isEmpty {
                list.append(SubjectPartition(
                    id: "GENERAL",
                    title: "GENERAL & PRACTICE NOTES",
                    subtitle: "Direct study notes and reference files",
                    isGeneralNotes: true,
                    materials: generalMats
                ))
            }
            
            // Include each module partition
            for mod in allModules {
                let modMats = allMaterials.filter { $0.moduleId == mod.id }
                list.append(SubjectPartition(
                    id: mod.id,
                    title: mod.name.uppercased(),
                    subtitle: mod.description.isEmpty ? nil : mod.description,
                    isGeneralNotes: false,
                    materials: modMats
                ))
            }
        } else if selectedTabKey == "GENERAL" {
            list.append(SubjectPartition(
                id: "GENERAL",
                title: "GENERAL & PRACTICE NOTES",
                subtitle: "Direct study notes and reference files",
                isGeneralNotes: true,
                materials: generalMats
            ))
        } else {
            // Selected a specific module ID
            if let mod = allModules.first(where: { $0.id == selectedTabKey }) {
                let modMats = allMaterials.filter { $0.moduleId == mod.id }
                list.append(SubjectPartition(
                    id: mod.id,
                    title: mod.name.uppercased(),
                    subtitle: mod.description.isEmpty ? nil : mod.description,
                    isGeneralNotes: false,
                    materials: modMats
                ))
            }
        }
        
        self.partitions = list
        self.emptyView.isHidden = !(allModules.isEmpty && allMaterials.isEmpty)
        self.tableView.reloadData()
    }
    
    private func renderTabs() {
        // Clear previous buttons
        tabsStackView.arrangedSubviews.forEach {
            tabsStackView.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        
        // 1. All Modules Tab
        let allBtn = createTabButton(title: "All Modules (\(allMaterials.count))", key: "ALL")
        tabsStackView.addArrangedSubview(allBtn)
        
        // 2. Practice Notes Tab (if direct files exist)
        let generalCount = allMaterials.filter { $0.isDirectSubjectFile }.count
        if generalCount > 0 {
            let genBtn = createTabButton(title: "📁 Practice Notes (\(generalCount))", key: "GENERAL")
            tabsStackView.addArrangedSubview(genBtn)
        }
        
        // 3. Module Tabs
        for mod in allModules {
            let count = allMaterials.filter { $0.moduleId == mod.id }.count
            let title = "\(mod.name) (\(count))"
            let btn = createTabButton(title: title, key: mod.id)
            tabsStackView.addArrangedSubview(btn)
        }
    }
    
    private func createTabButton(title: String, key: String) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .bold)
        btn.layer.cornerRadius = 16
        btn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14)
        
        let isSelected = (selectedTabKey == key)
        if isSelected {
            btn.backgroundColor = Theme.primary
            btn.setTitleColor(.black, for: .normal)
            btn.layer.borderWidth = 0
        } else {
            btn.backgroundColor = Theme.surface
            btn.setTitleColor(Theme.textSecondary, for: .normal)
            btn.layer.borderWidth = 1
            btn.layer.borderColor = Theme.borderOutline
        }
        
        btn.tag = key.hashValue
        btn.accessibilityIdentifier = key
        btn.addTarget(self, action: #selector(handleTabSelected(_:)), for: .touchUpInside)
        return btn
    }
    
    @objc private func handleTabSelected(_ sender: UIButton) {
        guard let key = sender.accessibilityIdentifier else { return }
        selectedTabKey = key
        rebuildPartitionsAndTabs()
    }
    
    // MARK: - UITableView DataSource & Delegate
    func numberOfSections(in tableView: UITableView) -> Int {
        return partitions.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let part = partitions[section]
        return part.materials.isEmpty ? 1 : part.materials.count
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let part = partitions[section]
        let headerView = UIView()
        headerView.backgroundColor = Theme.background
        
        let card = CustomCardView()
        card.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(card)
        
        let titleLabel = UILabel()
        titleLabel.text = part.isGeneralNotes ? "📁 \(part.title)" : "📖 \(part.title)"
        titleLabel.textColor = Theme.textPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 14, weight: .heavy)
        
        let badgeLabel = UILabel()
        badgeLabel.text = " \(part.materials.count) Files "
        badgeLabel.textColor = Theme.secondary
        badgeLabel.backgroundColor = Theme.secondaryContainer
        badgeLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        badgeLabel.layer.cornerRadius = 6
        badgeLabel.layer.masksToBounds = true
        badgeLabel.setContentHuggingPriority(.required, for: .horizontal)
        
        let topStack = UIStackView(arrangedSubviews: [titleLabel, badgeLabel])
        topStack.axis = .horizontal
        topStack.distribution = .equalSpacing
        topStack.alignment = .center
        
        let contentStack = UIStackView(arrangedSubviews: [topStack])
        contentStack.axis = .vertical
        contentStack.spacing = 4
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        
        if let sub = part.subtitle, !sub.isEmpty {
            let subLabel = UILabel()
            subLabel.text = sub
            subLabel.textColor = Theme.textSecondary
            subLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
            subLabel.numberOfLines = 2
            contentStack.addArrangedSubview(subLabel)
        }
        
        card.addSubview(contentStack)
        
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: headerView.topAnchor, constant: 6),
            card.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -4),
            card.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            
            contentStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            contentStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10),
            contentStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            contentStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12)
        ])
        
        return headerView
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        let part = partitions[section]
        return (part.subtitle != nil && !part.subtitle!.isEmpty) ? 68 : 50
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let part = partitions[indexPath.section]
        
        // Empty Module State Row
        if part.materials.isEmpty {
            let emptyCell = UITableViewCell(style: .default, reuseIdentifier: "EmptyModuleCell")
            emptyCell.backgroundColor = .clear
            emptyCell.selectionStyle = .none
            emptyCell.textLabel?.text = "No study files uploaded for this module yet."
            emptyCell.textLabel?.textColor = Theme.textSecondary
            emptyCell.textLabel?.font = UIFont.italicSystemFont(ofSize: 13)
            emptyCell.textLabel?.textAlignment = .center
            return emptyCell
        }
        
        let cell = tableView.dequeueReusableCell(withIdentifier: "MaterialCell", for: indexPath) as! MaterialCell
        let mat = part.materials[indexPath.row]
        let isDownloaded = DownloadManager.shared.isMaterialDownloaded(materialId: mat.id, fileName: mat.fileName)
        cell.configure(material: mat, isDownloaded: isDownloaded)
        cell.onActionTapped = { [weak self] in
            self?.openMaterial(mat)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let part = partitions[indexPath.section]
        guard !part.materials.isEmpty else { return }
        let mat = part.materials[indexPath.row]
        openMaterial(mat)
    }
    
    // MARK: - File Opening & Offline Handling
    private func openMaterial(_ material: Material) {
        let localUrl = DownloadManager.shared.getLocalFileUrl(materialId: material.id, fileName: material.fileName)
        
        // 1. If file already exists locally, open 100% OFFLINE!
        if FileManager.default.fileExists(atPath: localUrl.path) {
            displayFile(localUrl, title: material.title, fileType: material.fileType)
            return
        }
        
        // 2. File not yet downloaded locally
        guard !material.fileUrl.isEmpty else {
            let errAlert = UIAlertController(
                title: "Unavailable",
                message: "Download link for '\(material.fileName)' is not available yet.",
                preferredStyle: .alert
            )
            errAlert.addAction(UIAlertAction(title: "OK", style: .default))
            present(errAlert, animated: true)
            return
        }
        
        let alert = UIAlertController(
            title: "Downloading...",
            message: "Downloading '\(material.fileName)' to your iPad for offline access.",
            preferredStyle: .alert
        )
        present(alert, animated: true)
        
        DownloadManager.shared.downloadFile(from: material.fileUrl, materialId: material.id, fileName: material.fileName) { [weak self] result in
            alert.dismiss(animated: true) {
                switch result {
                case .success(let url):
                    self?.tableView.reloadData()
                    self?.displayFile(url, title: material.title, fileType: material.fileType)
                case .failure(let err):
                    let offlineAlert = UIAlertController(
                        title: "Offline - File Not Downloaded",
                        message: "Could not download '\(material.fileName)' because your iPad is offline or disconnected from data.\n\nPlease connect to Wi-Fi or data to download this file. Once downloaded, you can open and read it anytime offline.",
                        preferredStyle: .alert
                    )
                    offlineAlert.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(offlineAlert, animated: true)
                }
            }
        }
    }
    
    private func displayFile(_ url: URL, title: String, fileType: String) {
        if fileType.lowercased() == "pdf" {
            let pdfVC = PdfViewerViewController(fileUrl: url, title: title)
            navigationController?.pushViewController(pdfVC, animated: true)
        } else {
            docController = UIDocumentInteractionController(url: url)
            docController?.delegate = self
            docController?.presentPreview(animated: true)
        }
    }
    
    func documentInteractionControllerViewControllerForPreview(_ controller: UIDocumentInteractionController) -> UIViewController {
        return self
    }
}
