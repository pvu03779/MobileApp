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
    
    @IBOutlet weak var segmentedControl: UISegmentedControl!
    @IBOutlet weak var savedRecipesContainerView: UIView!
    @IBOutlet weak var creationsContainerView: UIView!
    
    private let emptyStateLabel = UILabel()
    
    private var savedRecipesVC: SavedRecipesViewController!
    private var creationsVC: CreationsViewController!
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupHeader()
        setupEmptyStateLabel()
        setupChildViewControllers()
        setupBindings()
        
        // Add action for the segmented control
        segmentedControl.addTarget(self, action: #selector(segmentedControlChanged(_:)), for: .valueChanged)
        
        // Set initial view state
        updateViewForSegment(index: 0)
    }
    
    // MARK: - Setup
    private func setupHeader() {
        self.title = "Profile"
    }
    
    private func setupEmptyStateLabel() {
        emptyStateLabel.textColor = .secondaryLabel
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyStateLabel)
        
        NSLayoutConstraint.activate([
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: savedRecipesContainerView.centerYAnchor), // Use one container as anchor
            emptyStateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 16),
            emptyStateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -16)
        ])
    }
    
    private func setupChildViewControllers() {
        savedRecipesVC = storyboard!.instantiateViewController(withIdentifier: "SavedRecipesViewController") as? SavedRecipesViewController
        addChild(savedRecipesVC)
        savedRecipesContainerView.addSubview(savedRecipesVC.view)
        savedRecipesVC.view.frame = savedRecipesContainerView.bounds
        savedRecipesVC.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        savedRecipesVC.didMove(toParent: self)
        
        creationsVC = storyboard!.instantiateViewController(withIdentifier: "CreationsViewController") as? CreationsViewController
        addChild(creationsVC)
        creationsContainerView.addSubview(creationsVC.view)
        creationsVC.view.frame = creationsContainerView.bounds
        creationsVC.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        creationsVC.didMove(toParent: self)
    }
    
    private func setupBindings() {
        let manager = ProfileManager.shared
        manager.$fullSavedRecipeDetails
            .receive(on: DispatchQueue.main)
            .sink { [weak self] recipes in
                self?.savedRecipesVC.update(with: recipes)
                self?.updateEmptyState()
            }
            .store(in: &cancellables)
            
        manager.$creations
            .receive(on: DispatchQueue.main)
            .sink { [weak self] creations in
                self?.creationsVC.update(with: creations)
                self?.updateEmptyState()
            }
            .store(in: &cancellables)
    }
    
    @objc private func segmentedControlChanged(_ sender: UISegmentedControl) {
        updateViewForSegment(index: sender.selectedSegmentIndex)
    }
    
    private func updateViewForSegment(index: Int) {
        if index == 0 {
            savedRecipesContainerView.isHidden = false
            creationsContainerView.isHidden = true
        } else {
            savedRecipesContainerView.isHidden = true
            creationsContainerView.isHidden = false
        }
        updateEmptyState()
    }
    
    private func updateEmptyState() {
        let manager = ProfileManager.shared
        let selectedIndex = segmentedControl.selectedSegmentIndex
        
        if selectedIndex == 0 {
            let isEmpty = manager.fullSavedRecipeDetails.isEmpty
            emptyStateLabel.text = "Your favourite list is empty."
            emptyStateLabel.isHidden = !isEmpty
        } else {
            let isEmpty = manager.creations.isEmpty
            emptyStateLabel.text = "You have no saved creations."
            emptyStateLabel.isHidden = !isEmpty
        }
    }
}
