//
//  HomeViewModel.swift
//  MobileApp
//
//  Created by Bach Viet on 11/10/2025.
//

import Foundation

// The data model structs (SpoonacularRecipe, etc.)
// are now correctly defined in SpoonacularAPIService.swift

@MainActor
class HomeViewModel: ObservableObject {
    
    // Renamed 'recipes' to 'searchResults' for clarity
    @Published var searchResults: [SpoonacularRecipe] = []
    
    // New properties for the discovery screen
    @Published var featuredRecipes: [SpoonacularRecipe] = []
    @Published var forYouRecipes: [SpoonacularRecipe] = []
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let apiService = SpoonacularAPIService()
    
    // Updated to fetch for both new sections
    func fetchInitialRecipes() async {
        guard featuredRecipes.isEmpty && forYouRecipes.isEmpty && !isLoading else { return }
        
        self.isLoading = true
        self.errorMessage = nil
        
        do {
            // Fetch recipes for the "Featured" horizontal list
            let featured = try await apiService.fetchRandomRecipes(count: 4)
            
            // Fetch recipes for the "For You" grid
            let forYou = try await apiService.fetchRandomRecipes(count: 4)
            
            self.featuredRecipes = featured
            self.forYouRecipes = forYou
            self.isLoading = false
            
        } catch {
            self.errorMessage = "Failed to fetch recipes. Please try again later."
            self.isLoading = false
        }
    }
    
    // Updated to populate the 'searchResults' array
    func search(for query: String) async {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            self.searchResults = []
            return
        }
        self.isLoading = true
        self.errorMessage = nil
        
        do {
            let fetchedRecipes = try await apiService.searchRecipes(query: query)
            self.searchResults = fetchedRecipes
        } catch {
            self.errorMessage = "Search failed. Please try again."
        }
        
        self.isLoading = false
    }
    
    // New function to clear search and return to discovery view
    func clearSearch() {
        searchResults = []
        errorMessage = nil
    }
}
