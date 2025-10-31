//
//  ExploreViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 14/10/2025.
//

import UIKit
import Combine

class ExploreViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    
    private let viewModel = ExploreViewModel()
    private var cancellables = Set<AnyCancellable>()
    private let infoLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupCollectionView()
        setupBindings()
        
        Task {
            await viewModel.fetchTrendingRecipes()
        }
    }
    
    private func setupUI() {
        self.title = "Explore"
        activityIndicator.hidesWhenStopped = true
        
        infoLabel.translatesAutoresizingMaskIntoConstraints = false
        infoLabel.textAlignment = .center
        infoLabel.textColor = .secondaryLabel
        infoLabel.numberOfLines = 0
        infoLabel.isHidden = true
        view.addSubview(infoLabel)
        
        NSLayoutConstraint.activate([
            infoLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            infoLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            infoLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            infoLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
    
    private func setupCollectionView() {
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.isHidden = true
        
        if let flowLayout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            flowLayout.estimatedItemSize = .zero
            flowLayout.minimumInteritemSpacing = 16
            flowLayout.minimumLineSpacing = 16
            flowLayout.sectionInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        }
    }
    
    private func setupBindings() {
        viewModel.$trendingRecipes
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.collectionView.reloadData()
            }
            .store(in: &cancellables)
            
        Publishers.CombineLatest(viewModel.$isLoading, viewModel.$errorMessage)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] (isLoading, errorMessage) in
                guard let self = self else { return }
                
                self.infoLabel.isHidden = true
                
                if isLoading {
                    self.activityIndicator.startAnimating()
                    self.collectionView.isHidden = true
                } else {
                    self.activityIndicator.stopAnimating()
                    if let errorMessage = errorMessage {
                        self.infoLabel.text = errorMessage
                        self.infoLabel.isHidden = false
                        self.collectionView.isHidden = true
                    } else if self.viewModel.trendingRecipes.isEmpty {
                        self.infoLabel.text = "No recipes found."
                        self.infoLabel.isHidden = false
                        self.collectionView.isHidden = true
                    } else {
                        self.collectionView.isHidden = false
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - UICollectionViewDataSource
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.trendingRecipes.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "ForYouCell", for: indexPath) as! ForYouRecipeCell
        cell.configure(with: viewModel.trendingRecipes[indexPath.item])
        return cell
    }
    
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        // Creates a 2-column grid layout
        let flowLayout = collectionViewLayout as! UICollectionViewFlowLayout
        let padding: CGFloat = flowLayout.sectionInset.left + flowLayout.sectionInset.right + flowLayout.minimumInteritemSpacing
        let availableWidth = collectionView.bounds.width - padding
        let itemWidth = availableWidth / 2
        return CGSize(width: itemWidth, height: 190)
    }
    
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let recipe = viewModel.trendingRecipes[indexPath.item]
        navigateToDetail(recipeId: recipe.id)
    }
    
    private func navigateToDetail(recipeId: Int) {
        guard let detailVC = storyboard?.instantiateViewController(withIdentifier: "RecipeDetailViewController") as? RecipeDetailViewController else {
            return
        }
        detailVC.recipeId = recipeId
        navigationController?.pushViewController(detailVC, animated: true)
    }
}
