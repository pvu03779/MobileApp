//
//  AuthenticationViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 13/10/2025.
//

import UIKit
import Combine

class AuthenticationViewController: UIViewController {
    
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var errorLabel: UILabel!
    @IBOutlet weak var signInButton: UIButton!
    @IBOutlet weak var createAccountButton: UIButton!
    private let viewModel = AuthenticationViewModel()
    private var cancellables = Set<AnyCancellable>()
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        errorLabel.text = ""
        setupBindings()
    }
    
    @IBAction func signInButtonTapped(_ sender: UIButton) {
        print("Sign In button was tapped!")
        viewModel.email = emailTextField.text ?? ""
        viewModel.password = passwordTextField.text ?? ""
        Task {
            await viewModel.signIn()
        }
    }
    
    @IBAction func createAccountButtonTapped(_ sender: UIButton) {
        print("Create Account button was tapped!")
        
        viewModel.email = emailTextField.text ?? ""
        viewModel.password = passwordTextField.text ?? ""
        Task {
            await viewModel.signUp()
        }
    }
    
    
    private func setupBindings() {
        viewModel.$errorMessage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                self?.errorLabel.text = message
                self?.errorLabel.isHidden = message.isEmpty
            }
            .store(in: &cancellables)
        
        viewModel.$isAuthenticated
            .receive(on: DispatchQueue.main)
            .filter { $0 == true }
            .sink { [weak self] _ in
                self?.navigateToHome()
            }
            .store(in: &cancellables)
    }
    
    private func navigateToHome() {
        guard let storyboard = self.storyboard else { return }
        
        let mainTabBarController = storyboard.instantiateViewController(withIdentifier: "MainTabBarController")
        
        
        ShoppingListManager.shared.loadShoppingList()
        ProfileManager.shared.loadDataForCurrentUser()
        
        if let window = view.window {
            window.rootViewController = mainTabBarController
            UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil, completion: nil)
        }
    }
}
