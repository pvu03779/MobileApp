//
//  ProfileViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 16/10/2025.
//

import UIKit
import FirebaseAuth
import Combine

class ProfileViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var savedRecipesContainerView: UIView!
    private let emptyStateLabel = UILabel()
    private var savedRecipesVC: SavedRecipesViewController!
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupHeader()
        setupEmptyStateLabel()
        setupChildViewController()
        setupBindings()
    }
    
    // MARK: - Setup
    private func setupHeader() {
        self.title = "Favourite List"
        
    }
    
    private func setupEmptyStateLabel() {
        emptyStateLabel.text = "Your favourite list is empty."
        emptyStateLabel.textColor = .secondaryLabel
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.isHidden = true
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyStateLabel)
        NSLayoutConstraint.activate([
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 16),
            emptyStateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -16)
        ])
    }
    
    private func setupChildViewController() {
        savedRecipesVC = storyboard!.instantiateViewController(withIdentifier: "SavedRecipesViewController") as? SavedRecipesViewController
        addChild(savedRecipesVC)
        savedRecipesContainerView.addSubview(savedRecipesVC.view)
        savedRecipesVC.view.frame = savedRecipesContainerView.bounds
        savedRecipesVC.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        savedRecipesVC.didMove(toParent: self)
    }
    
    private func setupBindings() {
        let manager = ProfileManager.shared
        manager.$fullSavedRecipeDetails
            .receive(on: DispatchQueue.main)
            .sink { [weak self] recipes in
                self?.savedRecipesVC.update(with: recipes)
                let isEmpty = recipes.isEmpty
                self?.emptyStateLabel.isHidden = !isEmpty
                self?.savedRecipesContainerView.isHidden = isEmpty
            }
            .store(in: &cancellables)
    }
}
