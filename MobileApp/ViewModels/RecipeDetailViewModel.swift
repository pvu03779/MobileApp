//
//  RecipeDetailViewModel.swift
//  MobileApp
//
//  Created by Bach Viet on 12/10/2025.
//

import Foundation

@MainActor
class RecipeDetailViewModel: ObservableObject {
    @Published var recipeDetail: RecipeDetail?
    @Published var recipeVideo: SpoonacularVideo? // Add property to hold video info
    @Published var isLoading = false
    @Published var isLoadingVideo = false // Separate loading state for video
    @Published var errorMessage: String?

    private let apiService = SpoonacularAPIService()

    func loadRecipeDetails(id: Int) async {
        isLoading = true
        errorMessage = nil
        recipeDetail = nil // Clear old details
        recipeVideo = nil  // Clear old video

        do {
            // Fetch main details first
            let detail = try await apiService.fetchRecipeDetails(id: id)
            self.recipeDetail = detail
            isLoading = false // Stop main loading indicator

            // After getting details, fetch the video using the title
            await loadRecipeVideo(query: detail.title)

        } catch {
            errorMessage = "Failed to load recipe details. Please go back and try again."
            isLoading = false
            isLoadingVideo = false // Ensure video loading also stops on main error
        }
    }

    // New function to load video separately
    func loadRecipeVideo(query: String) async {
        guard !query.isEmpty else { return }

        isLoadingVideo = true
        // Keep errorMessage nil unless video fetching specifically fails
        // errorMessage = nil

        do {
            self.recipeVideo = try await apiService.fetchRecipeVideo(query: query)
            if recipeVideo == nil {
                print("DEBUG: No video found for query: \(query)")
            } else {
                 print("DEBUG: Found video: \(recipeVideo!.title)")
            }
        } catch {
            // Only set error message if main details loaded okay but video failed
            if self.recipeDetail != nil {
                 print("DEBUG: Failed to load recipe video: \(error.localizedDescription)")
                 // Optionally set an error message specific to video loading
                 // self.errorMessage = "Could not load recipe video."
            }
            // Ensure video loading indicator stops even if main details already loaded
             self.recipeVideo = nil // Clear any partial video info on error
        }
        isLoadingVideo = false
    }
}
