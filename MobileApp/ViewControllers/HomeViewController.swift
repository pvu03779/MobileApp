//
//  HomeViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 14/10/2025.
//

import UIKit
import Combine

class HomeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UISearchControllerDelegate {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var discoveryScrollView: UIScrollView!
    @IBOutlet weak var featuredCollectionView: UICollectionView!
    @IBOutlet weak var forYouCollectionView: UICollectionView!
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet weak var discoveryContentView: UIView!
    @IBOutlet weak var forYouCollectionViewHeightConstraint: NSLayoutConstraint!

    private let viewModel = HomeViewModel()
    private var cancellables = Set<AnyCancellable>()
    private let searchController = UISearchController(searchResultsController: nil)
    
    private let infoLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupMenuButton()
        setupUI()
        setupTableView()
        setupCollectionViews()
        setupSearchController()
        setupBindings()
        
        Task {
            await viewModel.fetchInitialRecipes()
        }
    }
    
    private func setupUI() {
        self.title = "Home"
        
        activityIndicator.hidesWhenStopped = true
        
        infoLabel.translatesAutoresizingMaskIntoConstraints = false
        infoLabel.textAlignment = .center
        infoLabel.textColor = .secondaryLabel
        infoLabel.numberOfLines = 0
        view.addSubview(infoLabel)
        NSLayoutConstraint.activate([
            infoLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            infoLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            infoLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            infoLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }

    private func setupMenuButton() {
        let aboutAction = UIAction(title: "About", image: UIImage(systemName: "info.circle")) { [weak self] _ in
            self?.navigateToAboutScreen()
        }
        
        let logoutAction = UIAction(title: "Log Out", image: UIImage(systemName: "rectangle.portrait.and.arrow.right"), attributes: .destructive) { _ in
            ProfileManager.shared.signOut()
        }
        
        let menu = UIMenu(title: "", children: [aboutAction, logoutAction])
        let menuButton = UIBarButtonItem(image: UIImage(systemName: "person.crop.circle"), menu: menu)
        menuButton.tintColor = .systemOrange
        navigationItem.rightBarButtonItem = menuButton
    }

   private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 100
        tableView.isHidden = true
    }
    
    private func setupCollectionViews() {
        featuredCollectionView.dataSource = self
        featuredCollectionView.delegate = self
        
        forYouCollectionView.dataSource = self
        forYouCollectionView.delegate = self
        forYouCollectionView.isScrollEnabled = false
    }
    
    private func setupSearchController() {
        navigationItem.searchController = searchController
        searchController.delegate = self // Set delegate to handle dismissal
        searchController.searchBar.delegate = self
        searchController.searchBar.placeholder = "What do you want to cook?"
        searchController.obscuresBackgroundDuringPresentation = false
        navigationItem.hidesSearchBarWhenScrolling = false
    }

    private func setupBindings() {
        viewModel.$featuredRecipes
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.featuredCollectionView.reloadData()
            }
            .store(in: &cancellables)
            
        viewModel.$forYouRecipes
            .receive(on: DispatchQueue.main)
            .sink { [weak self] recipes in
                self?.forYouCollectionView.reloadData()
                self?.updateForYouCollectionHeight(itemCount: recipes.count)
            }
            .store(in: &cancellables)
            
        viewModel.$searchResults
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.tableView.reloadData()
            }
            .store(in: &cancellables)
            
        Publishers.CombineLatest3(viewModel.$isLoading, viewModel.$errorMessage, viewModel.$searchResults)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] (isLoading, errorMessage, searchResults) in
                guard let self = self else { return }
                
                self.activityIndicator.stopAnimating()
                self.infoLabel.isHidden = true
                self.discoveryScrollView.isHidden = true
                self.tableView.isHidden = true

                if isLoading {
                    self.activityIndicator.startAnimating()
                } else if let errorMessage = errorMessage {
                    self.infoLabel.text = errorMessage
                    self.infoLabel.isHidden = false
                } else if !searchResults.isEmpty {
                    self.tableView.isHidden = false
                } else if self.searchController.isActive {
                    self.infoLabel.text = "No results found. Try a different search."
                    self.infoLabel.isHidden = false
                } else {
                    self.discoveryScrollView.isHidden = false
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Dynamic Height Helper
    private func updateForYouCollectionHeight(itemCount: Int) {
        let itemsPerRow = 2
        let rowCount = (itemCount + itemsPerRow - 1) / itemsPerRow
        let rowHeight: CGFloat = 190
        let spacing: CGFloat = 16
        let totalHeight = CGFloat(rowCount) * rowHeight + CGFloat(rowCount - 1) * spacing
        
        forYouCollectionViewHeightConstraint.constant = totalHeight
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if collectionView == featuredCollectionView {
            return viewModel.featuredRecipes.count
        }
        if collectionView == forYouCollectionView {
            return viewModel.forYouRecipes.count
        }
        return 0
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if collectionView == featuredCollectionView {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "FeaturedCell", for: indexPath) as! FeaturedRecipeCell
            cell.configure(with: viewModel.featuredRecipes[indexPath.item])
            return cell
        }
        
        if collectionView == forYouCollectionView {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "ForYouCell", for: indexPath) as! ForYouRecipeCell
            cell.configure(with: viewModel.forYouRecipes[indexPath.item])
            return cell
        }
        
        return UICollectionViewCell()
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        
        if collectionView == featuredCollectionView {
            return CGSize(width: 150, height: 210)
        }
        
        if collectionView == forYouCollectionView {
            let flowLayout = collectionViewLayout as! UICollectionViewFlowLayout
            let padding: CGFloat = flowLayout.sectionInset.left + flowLayout.sectionInset.right + flowLayout.minimumInteritemSpacing
            let availableWidth = forYouCollectionView.bounds.width - padding
            let itemWidth = availableWidth / 2
            return CGSize(width: itemWidth, height: 190)
        }
        
        return .zero
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let recipe: SpoonacularRecipe
        
        if collectionView == featuredCollectionView {
            recipe = viewModel.featuredRecipes[indexPath.item]
        } else if collectionView == forYouCollectionView {
            recipe = viewModel.forYouRecipes[indexPath.item]
        } else {
            return
        }
        
        navigateToDetail(recipeId: recipe.id)
    }

    // MARK: - UITableViewDataSource
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.searchResults.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "SearchResultCell", for: indexPath) as? SearchResultTableViewCell else {
            return UITableViewCell()
        }
        cell.configure(with: viewModel.searchResults[indexPath.row])
        return cell
    }
    
    // MARK: - UITableViewDelegate
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let recipe = viewModel.searchResults[indexPath.row]
        
        guard let detailVC = storyboard?.instantiateViewController(withIdentifier: "RecipeDetailViewController") as? RecipeDetailViewController else {
            return
        }
        
        detailVC.recipeId = recipe.id
        
        navigationController?.pushViewController(detailVC, animated: true)
    }
    
    // MARK: - Navigation
    private func navigateToDetail(recipeId: Int) {
        guard let detailVC = storyboard?.instantiateViewController(withIdentifier: "RecipeDetailViewController") as? RecipeDetailViewController else {
            return
        }
        detailVC.recipeId = recipeId
        navigationController?.pushViewController(detailVC, animated: true)
    }
    
    private func navigateToAboutScreen() {
        let aboutVC = storyboard!.instantiateViewController(withIdentifier: "AboutViewController")
        self.navigationController?.pushViewController(aboutVC, animated: true)
    }
    
    // MARK: - UISearchBarDelegate
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        guard let searchText = searchBar.text, !searchText.isEmpty else { return }
        discoveryScrollView.isHidden = true
        Task {
            await viewModel.search(for: searchText)
        }
    }
    
    // MARK: - UISearchControllerDelegate
    func didDismissSearchController(_ searchController: UISearchController) {
        viewModel.clearSearch()
        discoveryScrollView.isHidden = false
    }
}

class SearchResultTableViewCell: UITableViewCell {

    @IBOutlet weak var recipeImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    
    private var imageLoadingTask: URLSessionDataTask?

    override func awakeFromNib() {
        super.awakeFromNib()

        recipeImageView.layer.cornerRadius = 8
        recipeImageView.contentMode = .scaleAspectFill
        recipeImageView.clipsToBounds = true
    }
    
    func configure(with recipe: SpoonacularRecipe) {
        titleLabel.text = recipe.title
        
        recipeImageView.image = UIImage(systemName: "photo")
        
        imageLoadingTask?.cancel()
        if let imageUrlString = recipe.image {
            imageLoadingTask = recipeImageView.loadImage(fromURL: imageUrlString)
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageLoadingTask?.cancel()
        recipeImageView.image = nil
        titleLabel.text = nil
    }
}
