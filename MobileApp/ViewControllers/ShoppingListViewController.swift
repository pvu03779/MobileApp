import UIKit
import Combine

class ShoppingListViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate {
    @IBOutlet weak var tableView: UITableView!
    
    private let manager = ShoppingListManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    private var filteredGroups: [ShoppingListGroup] = []
    private let searchController = UISearchController(searchResultsController: nil)
    
    private let emptyStateLabel = UILabel()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        setupSearchController()
        setupBindings()
        manager.loadShoppingList()
    }
    
    private func setupUI() {
        self.title = "Shopping List"
        
        emptyStateLabel.text = "Your shopping list is empty."
        emptyStateLabel.textColor = .secondaryLabel
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.isHidden = true
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(emptyStateLabel, belowSubview: tableView)
        
        NSLayoutConstraint.activate([
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 20),
            emptyStateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -20)
        ])
    }
    
    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.sectionHeaderHeight = UITableView.automaticDimension
        tableView.estimatedSectionHeaderHeight = 44
    }
    
    private func setupSearchController() {
        navigationItem.searchController = searchController
        searchController.searchBar.delegate = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search Ingredients or Recipes"
    }
    
    private func setupBindings() {
        manager.$shoppingListGroups
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                print("ShoppingListVC: Received update from manager.")
                self?.applySearchFilter()
            }
            .store(in: &cancellables)
    }
    
    private func updateEmptyState(isEmpty: Bool) {
        tableView.isHidden = isEmpty
        emptyStateLabel.isHidden = !isEmpty
        print("ShoppingListVC: Updating empty state. Is empty: \(isEmpty)")
    }
    
    // MARK: - Search Logic
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        applySearchFilter()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        applySearchFilter()
    }
    
    private func applySearchFilter() {
        let searchText = searchController.searchBar.text ?? ""
        print("ShoppingListVC: Applying filter with search text: '\(searchText)'")
        
        if searchText.isEmpty {
            filteredGroups = manager.shoppingListGroups
        } else {
            filteredGroups = manager.shoppingListGroups.compactMap { group in
                if group.recipeTitle.localizedCaseInsensitiveContains(searchText) {
                    return group
                }
                let matchingItems = group.items.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
                if !matchingItems.isEmpty {
                    return ShoppingListGroup(id: group.id, recipeTitle: group.recipeTitle, items: matchingItems)
                }
                return nil
            }
        }
        print("ShoppingListVC: Filtered groups count: \(filteredGroups.count)")
        tableView.reloadData()
        updateEmptyState(isEmpty: filteredGroups.isEmpty)
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return filteredGroups.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard section < filteredGroups.count else { return 0 }
        return filteredGroups[section].items.count
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard section < filteredGroups.count,
              let headerCell = tableView.dequeueReusableCell(withIdentifier: "ShoppingListHeaderCell") as? ShoppingListHeaderCell else {
            print("Error: Could not dequeue ShoppingListHeaderCell or section index out of bounds.")
            return nil
        }
        
        let group = filteredGroups[section]
        headerCell.configure(with: group)
        
        headerCell.deleteAction = { [weak self] recipeId in
            print("Delete action closure triggered in VC for ID: \(recipeId)")
            self?.deleteGroup(recipeId: recipeId)
        }
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(headerTapped(_:)))
        headerCell.recipeTitleLabel.tag = group.id
        headerCell.recipeTitleLabel.isUserInteractionEnabled = true
        headerCell.recipeTitleLabel.addGestureRecognizer(tapGesture)
        
        return headerCell
    }
    
    func tableView(_ tableView: UITableView, estimatedHeightForHeaderInSection section: Int) -> CGFloat {
        return 44
    }
    
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard indexPath.section < filteredGroups.count,
              indexPath.row < filteredGroups[indexPath.section].items.count,
              let cell = tableView.dequeueReusableCell(withIdentifier: "ShoppingItemCell", for: indexPath) as? ShoppingListItemCell else {
            return UITableViewCell()
        }
        let item = filteredGroups[indexPath.section].items[indexPath.row]
        cell.configure(with: item)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.section < filteredGroups.count,
              indexPath.row < filteredGroups[indexPath.section].items.count else { return }
        
        let group = filteredGroups[indexPath.section]
        let item = group.items[indexPath.row]
        manager.toggleCompleted(for: item, in: group)
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete,
              indexPath.section < filteredGroups.count,
              indexPath.row < filteredGroups[indexPath.section].items.count else { return }
        
        let group = filteredGroups[indexPath.section]
        let item = group.items[indexPath.row]
        manager.remove(ingredientId: item.id, from: group.id)
    }
    
    func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        return .delete
    }
    
    @objc func headerTapped(_ sender: UITapGestureRecognizer) {
        guard let recipeId = sender.view?.tag else { return }
        print("Header tapped for recipe ID: \(recipeId)")
        navigateToRecipeDetail(recipeId: recipeId)
    }
    
    private func deleteGroup(recipeId: Int) {
        print("VC: deleteGroup function called for recipe ID: \(recipeId)")
        guard let group = manager.shoppingListGroups.first(where: { $0.id == recipeId }) else {
            return
        }
        
        let alert = UIAlertController(
            title: "Delete Recipe Items?",
            message: "Are you sure you want to remove all items for '\(group.recipeTitle)' from your shopping list?",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            print("VC: Confirmed Deletion for recipe ID: \(recipeId)")
            self?.manager.removeGroup(recipeId: recipeId)
        })
        present(alert, animated: true)
    }
    
    
    private func navigateToRecipeDetail(recipeId: Int) {
        guard let detailVC = storyboard?.instantiateViewController(withIdentifier: "RecipeDetailViewController") as? RecipeDetailViewController else {
            return
        }
        detailVC.recipeId = recipeId
        if let navController = self.navigationController {
            navController.pushViewController(detailVC, animated: true)
        } else {
            print("Error: ShoppingListViewController does not have a navigation controller.")
        }
    }
}

class ShoppingListItemCell: UITableViewCell {
    @IBOutlet weak var checkmarkImageView: UIImageView!
    @IBOutlet weak var nameLabel: UILabel!
    
    func configure(with item: ShoppingListItem) {
        let attributedString = NSMutableAttributedString(string: item.name)
        let range = NSRange(location: 0, length: attributedString.length)
        
        let iconName = item.isCompleted ? "checkmark.circle.fill" : "circle"
        checkmarkImageView.image = UIImage(systemName: iconName)
        checkmarkImageView.tintColor = item.isCompleted ? .systemGray : .systemOrange
        
        if item.isCompleted {
            attributedString.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: range)
            nameLabel.textColor = .secondaryLabel
        } else {
            attributedString.removeAttribute(.strikethroughStyle, range: range)
            nameLabel.textColor = .label
        }
        nameLabel.attributedText = attributedString
    }
}

class ShoppingListHeaderCell: UITableViewCell {
    @IBOutlet weak var recipeTitleLabel: UILabel!
    @IBOutlet weak var deleteButton: UIButton!
    
    var deleteAction: ((Int) -> Void)?
    var recipeId: Int?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        deleteButton.addTarget(self, action: #selector(deleteButtonTapped), for: .touchUpInside)
        deleteButton.isUserInteractionEnabled = true
        contentView.isUserInteractionEnabled = true
        print("HeaderCell awakeFromNib - deleteButton target added.")
    }
    
    func configure(with group: ShoppingListGroup) {
        recipeTitleLabel.text = group.recipeTitle
        recipeId = group.id
        self.tag = group.id
        print("HeaderCell configured for recipe ID: \(group.id)")
    }
    
    @objc private func deleteButtonTapped() {
        guard let id = recipeId else {
            print("HeaderCell Error: recipeId is nil in deleteButtonTapped.")
            return
        }
        print("HeaderCell: Delete button action selector fired for recipe ID \(id).")
        deleteAction?(id)
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        print("HeaderCell prepareForReuse - Resetting cell.")
        deleteAction = nil
        recipeId = nil
        recipeTitleLabel.text = nil
        recipeTitleLabel.gestureRecognizers?.forEach { recipeTitleLabel.removeGestureRecognizer($0) }
    }
}
