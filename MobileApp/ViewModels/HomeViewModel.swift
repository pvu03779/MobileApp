//
//  HomeViewModel.swift
//  MobileApp
//
//  Created by Bach Viet on 11/10/2025.
//

import Foundation

@MainActor
class HomeViewModel: ObservableObject {
    
    @Published var searchResults: [SpoonacularRecipe] = []
    @Published var featuredRecipes: [SpoonacularRecipe] = []
    @Published var forYouRecipes: [SpoonacularRecipe] = []
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let apiService = SpoonacularAPIService()
    
    func fetchInitialRecipes() async {
        guard featuredRecipes.isEmpty && forYouRecipes.isEmpty && !isLoading else { return }
        
        self.isLoading = true
        self.errorMessage = nil
        
        do {
            let featured = try await apiService.fetchRandomRecipes(count: 4)
            let forYou = try await apiService.fetchRandomRecipes(count: 4)
            
            self.featuredRecipes = featured
            self.forYouRecipes = forYou
            self.isLoading = false
            
        } catch {
            self.errorMessage = "Failed to fetch recipes. Please try again later."
            self.isLoading = false
        }
    }
    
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
    
    func clearSearch() {
        searchResults = []
        errorMessage = nil
    }
}
