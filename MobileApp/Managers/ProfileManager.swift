//
//  ProfileManager.swift
//  MobileApp
//
//  Created by Bach Viet on 12/10/2025.
//

import Foundation
import FirebaseAuth
import Combine

extension Notification.Name {
    static let didSignOut = Notification.Name("didSignOutNotification")
}

struct SavedRecipe: Codable, Identifiable {
    var id: Int { recipeId }
    let recipeId: Int
    let savedAt: Date
}

struct Creation: Codable, Identifiable {
    var id = UUID()
    let originalRecipeId: Int
    let recipeTitle: String
    let imageUrl: String
    let createdAt: Date
}

@MainActor
class ProfileManager: ObservableObject {
    static let shared = ProfileManager()
    
    @Published var savedRecipes: [SavedRecipe] = []
    @Published var creations: [Creation] = []
    @Published var fullSavedRecipeDetails: [RecipeDetail] = []
    
    private let apiService = SpoonacularAPIService()
    
    private var cancellables = Set<AnyCancellable>()
    private var savedRecipesKey: String {
        guard let userId = Auth.auth().currentUser?.uid else { return "savedRecipes_default" }
        return "savedRecipes_\(userId)"
    }
    
    private var creationsKey: String {
        guard let userId = Auth.auth().currentUser?.uid else { return "creations_default" }
        return "creations_\(userId)"
    }
    
    private init() {
        self.$savedRecipes
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task {
                    await self?.fetchDetailsForSavedRecipes()
                }
            }
            .store(in: &cancellables)
    }
    
    func loadDataForCurrentUser() {
        print("ProfileManager: Loading data for current user...")
        loadSavedRecipes()
        loadCreations()
        
        Task {
            await fetchDetailsForSavedRecipes()
        }
    }
    
    func clearLocalData() {
        print("ProfileManager: Clearing local data...")
        savedRecipes = []
        creations = []
        fullSavedRecipeDetails = []
    }
    
    // MARK: - Persistence (UserDefaults)
    
    private func saveSavedRecipes() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(savedRecipes)
            UserDefaults.standard.set(data, forKey: savedRecipesKey)
        } catch {
            print("Error encoding saved recipes: \(error)")
        }
    }
    
    private func loadSavedRecipes() {
        guard let data = UserDefaults.standard.data(forKey: savedRecipesKey) else {
            self.savedRecipes = []
            return
        }
        do {
            let decoder = JSONDecoder()
            self.savedRecipes = try decoder.decode([SavedRecipe].self, from: data)
        } catch {
            print("Error decoding saved recipes: \(error)")
            self.savedRecipes = []
        }
    }
    
    private func saveCreations() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(creations)
            UserDefaults.standard.set(data, forKey: creationsKey)
        } catch {
            print("Error encoding creations: \(error)")
        }
    }
    
    private func loadCreations() {
        guard let data = UserDefaults.standard.data(forKey: creationsKey) else {
            self.creations = []
            return
        }
        do {
            let decoder = JSONDecoder()
            self.creations = try decoder.decode([Creation].self, from: data)
        } catch {
            print("Error decoding creations: \(error)")
            self.creations = []
        }
    }
    
    // MARK: - Public Methods
    
    private func fetchDetailsForSavedRecipes() async {
        var details: [RecipeDetail] = []
        await withTaskGroup(of: RecipeDetail?.self) { group in
            for recipe in savedRecipes {
                group.addTask {
                    return try? await self.apiService.fetchRecipeDetails(id: recipe.recipeId)
                }
            }
            
            for await detail in group {
                if let detail = detail {
                    details.append(detail)
                }
            }
        }
        self.fullSavedRecipeDetails = details
    }
    
    func signOut() {
        clearLocalData()
        
        // *** CLEAR LOCAL SHOPPING LIST ***
        ShoppingListManager.shared.clearShoppingList()
        
        try? Auth.auth().signOut()
        NotificationCenter.default.post(name: .didSignOut, object: nil)
    }
    
    func isRecipeSaved(id: Int) -> Bool {
        return savedRecipes.contains(where: { $0.recipeId == id })
    }
    
    func saveFavoriteRecipe(id: Int) {
        guard !isRecipeSaved(id: id) else { return }
        
        let newSavedRecipe = SavedRecipe(recipeId: id, savedAt: Date())
        savedRecipes.append(newSavedRecipe)
        saveSavedRecipes()
    }

    func removeFavoriteRecipe(id: Int) {
        savedRecipes.removeAll { $0.recipeId == id }
        fullSavedRecipeDetails.removeAll { $0.id == id }
        saveSavedRecipes()
    }
    
    func saveCreation(recipeId: Int, recipeTitle: String, imageData: Data) {
        guard let imageFileName = FileManagerHelper.shared.saveImage(imageData: imageData) else {
            print("Error saving image to disk")
            return
        }
        
        let newCreation = Creation(
            originalRecipeId: recipeId,
            recipeTitle: recipeTitle,
            imageUrl: imageFileName,
            createdAt: Date()
        )
        
        creations.insert(newCreation, at: 0)
        saveCreations()
    }
}
