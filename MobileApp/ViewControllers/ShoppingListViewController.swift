import UIKit
import Combine

class ShoppingListViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate {
    
    // MARK: - Outlets
    @IBOutlet weak var tableView: UITableView!
    
    // MARK: - Properties
    private let manager = ShoppingListManager.shared // Using local storage manager now
    private var cancellables = Set<AnyCancellable>()
    
    private var filteredGroups: [ShoppingListGroup] = []
    private let searchController = UISearchController(searchResultsController: nil)
    
    private let emptyStateLabel = UILabel()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        setupSearchController()
        setupBindings()
        manager.loadShoppingList() // Ensure data is loaded initially
    }
    
    // MARK: - Setup
    private func setupUI() {
        self.title = "Shopping List"
        
        emptyStateLabel.text = "Your shopping list is empty."
        emptyStateLabel.textColor = .secondaryLabel
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.isHidden = true // Start hidden
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(emptyStateLabel, belowSubview: tableView) // Add behind table
        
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
        tableView.estimatedSectionHeaderHeight = 44 // Adjust if needed
    }
    
    private func setupSearchController() {
        navigationItem.searchController = searchController
        searchController.searchBar.delegate = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search Ingredients or Recipes" // Updated placeholder
    }
    
    private func setupBindings() {
        manager.$shoppingListGroups
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in // No need for groups parameter if manager holds the source
                print("ShoppingListVC: Received update from manager.")
                self?.applySearchFilter() // Re-filter and reload
            }
            .store(in: &cancellables)
    }
    
    private func updateEmptyState(isEmpty: Bool) {
        // Only update visibility, constraints handle positioning
        tableView.isHidden = isEmpty
        emptyStateLabel.isHidden = !isEmpty
        print("ShoppingListVC: Updating empty state. Is empty: \(isEmpty)")
    }
    
    // MARK: - Search Logic
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        applySearchFilter()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        applySearchFilter() // Re-apply filter when cancel is tapped
    }
    
    private func applySearchFilter() {
        let searchText = searchController.searchBar.text ?? ""
        print("ShoppingListVC: Applying filter with search text: '\(searchText)'")
        
        if searchText.isEmpty {
            filteredGroups = manager.shoppingListGroups // Use the loaded list
        } else {
            filteredGroups = manager.shoppingListGroups.compactMap { group in
                if group.recipeTitle.localizedCaseInsensitiveContains(searchText) {
                    return group // Include whole group if title matches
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
        updateEmptyState(isEmpty: filteredGroups.isEmpty) // Update based on filtered results
    }
    
    // MARK: - UITableViewDataSource
    func numberOfSections(in tableView: UITableView) -> Int {
        return filteredGroups.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // Return 0 rows if filteredGroups is empty for this section somehow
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
        
        // Assign the delete action
        headerCell.deleteAction = { [weak self] recipeId in
            print("Delete action closure triggered in VC for ID: \(recipeId)")
            self?.deleteGroup(recipeId: recipeId)
        }
        
        // CRITICAL: Add tap gesture to the LABEL, not the entire contentView
        // This prevents the gesture from intercepting button taps
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(headerTapped(_:)))
        headerCell.recipeTitleLabel.tag = group.id
        headerCell.recipeTitleLabel.isUserInteractionEnabled = true
        headerCell.recipeTitleLabel.addGestureRecognizer(tapGesture)
        
        // CHANGE: Return the cell itself, not contentView
        return headerCell
    }
    
    // Set estimated height for dynamic sizing
    func tableView(_ tableView: UITableView, estimatedHeightForHeaderInSection section: Int) -> CGFloat {
        return 44
    }
    
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        // Check bounds safely
        guard indexPath.section < filteredGroups.count,
              indexPath.row < filteredGroups[indexPath.section].items.count,
              let cell = tableView.dequeueReusableCell(withIdentifier: "ShoppingItemCell", for: indexPath) as? ShoppingListItemCell else {
            return UITableViewCell() // Return empty cell if something is wrong
        }
        let item = filteredGroups[indexPath.section].items[indexPath.row]
        cell.configure(with: item)
        return cell
    }
    
    // MARK: - UITableViewDelegate
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        // Check bounds safely
        guard indexPath.section < filteredGroups.count,
              indexPath.row < filteredGroups[indexPath.section].items.count else { return }
        
        let group = filteredGroups[indexPath.section]
        let item = group.items[indexPath.row]
        // No Task needed for UserDefaults version of manager
        manager.toggleCompleted(for: item, in: group)
    }
    
    // Swipe to Delete Item
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        // Check bounds safely
        guard editingStyle == .delete,
              indexPath.section < filteredGroups.count,
              indexPath.row < filteredGroups[indexPath.section].items.count else { return }
        
        let group = filteredGroups[indexPath.section]
        let item = group.items[indexPath.row]
        // No Task needed for UserDefaults version of manager
        manager.remove(ingredientId: item.id, from: group.id)
    }
    
    // Prevent swipe-to-delete action on the header itself
    func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        return .delete // Only allow delete for rows (items)
    }
    
    // MARK: - Actions & Navigation
    
    // Navigate to Detail when header title is tapped (Added Tap Gesture in configure)
    @objc func headerTapped(_ sender: UITapGestureRecognizer) {
        guard let recipeId = sender.view?.tag else { return }
        print("Header tapped for recipe ID: \(recipeId)")
        navigateToRecipeDetail(recipeId: recipeId)
    }
    
    // Function called by the header cell's delete button action
    private func deleteGroup(recipeId: Int) {
        print("VC: deleteGroup function called for recipe ID: \(recipeId)") // Debugging
        guard let group = manager.shoppingListGroups.first(where: { $0.id == recipeId }) else {
            print("VC Error: Could not find group with ID \(recipeId) to delete.") // Debugging
            return
        }
        
        let alert = UIAlertController(
            title: "Delete Recipe Items?",
            message: "Are you sure you want to remove all items for '\(group.recipeTitle)' from your shopping list?",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            print("VC: Confirmed Deletion for recipe ID: \(recipeId)") // Debugging
            self?.manager.removeGroup(recipeId: recipeId) // Call manager (local storage)
        })
        present(alert, animated: true)
    }
    
    
    private func navigateToRecipeDetail(recipeId: Int) {
        guard let detailVC = storyboard?.instantiateViewController(withIdentifier: "RecipeDetailViewController") as? RecipeDetailViewController else {
            return
        }
        detailVC.recipeId = recipeId
        // Ensure navigationController is available (might not be if presented modally)
        if let navController = self.navigationController {
            navController.pushViewController(detailVC, animated: true)
        } else {
            print("Error: ShoppingListViewController does not have a navigation controller.")
            // Present modally as a fallback?
            // present(detailVC, animated: true)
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
        // **Consistency Check**: Use gray for completed, green for active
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
    
    var deleteAction: ((Int) -> Void)? // Closure property
    var recipeId: Int?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Ensure action target is set
        deleteButton.addTarget(self, action: #selector(deleteButtonTapped), for: .touchUpInside)
        // Ensure user interaction is enabled for the button
        deleteButton.isUserInteractionEnabled = true
        contentView.isUserInteractionEnabled = true // Ensure content view allows interaction
        print("HeaderCell awakeFromNib - deleteButton target added.") // Debugging
    }
    
    func configure(with group: ShoppingListGroup) {
        recipeTitleLabel.text = group.recipeTitle
        recipeId = group.id
        self.tag = group.id // Set tag for VC's title tap gesture
        print("HeaderCell configured for recipe ID: \(group.id)") // Debugging
    }
    
    @objc private func deleteButtonTapped() {
        guard let id = recipeId else {
            print("HeaderCell Error: recipeId is nil in deleteButtonTapped.") // Debugging
            return
        }
        print("HeaderCell: Delete button action selector fired for recipe ID \(id).") // Debugging
        deleteAction?(id) // Execute the closure
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        print("HeaderCell prepareForReuse - Resetting cell.")
        deleteAction = nil
        recipeId = nil
        recipeTitleLabel.text = nil
        // Remove gesture recognizers from the LABEL
        recipeTitleLabel.gestureRecognizers?.forEach { recipeTitleLabel.removeGestureRecognizer($0) }
    }
}
