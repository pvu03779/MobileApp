//
//  ExploreViewModel.swift
//  MobileApp
//
//  Created by Bach Viet on 14/10/2025.
//

import Foundation

@MainActor
class ExploreViewModel: ObservableObject {
    
    @Published var trendingRecipes: [SpoonacularRecipe] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let apiService = SpoonacularAPIService()
    
    func fetchTrendingRecipes() async {
        guard trendingRecipes.isEmpty && !isLoading else { return }
        
        self.isLoading = true
        self.errorMessage = nil
        
        do {
            let recipes = try await apiService.fetchRandomRecipes(count: 20)
            self.trendingRecipes = recipes
            self.isLoading = false
            
        } catch {
            self.errorMessage = "Failed to fetch recipes. Please try again later."
            self.isLoading = false
        }
    }
}
