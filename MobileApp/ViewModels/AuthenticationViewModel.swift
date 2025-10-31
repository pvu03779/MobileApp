//
//  AuthenticationViewModel.swift
//  MobileApp
//
//  Created by Bach Viet on 12/10/2025.
//

import Foundation
import FirebaseAuth
import Combine

@MainActor
class AuthenticationViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var errorMessage = ""
    @Published var isAuthenticated = false
    
    func signIn() async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in both email and password."
            return
        }
        
        do {
            try await Auth.auth().signIn(withEmail: email, password: password)
            errorMessage = ""
            DispatchQueue.main.async {
                            self.isAuthenticated = true
                        }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func signUp() async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in both email and password."
            return
        }
        
        do {
            try await Auth.auth().createUser(withEmail: email, password: password)
            errorMessage = ""
            DispatchQueue.main.async {
                            self.isAuthenticated = true
                        }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
