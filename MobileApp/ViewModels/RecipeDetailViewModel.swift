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
    @Published var recipeVideo: SpoonacularVideo?
    @Published var isLoading = false
    @Published var isLoadingVideo = false
    @Published var errorMessage: String?

    private let apiService = SpoonacularAPIService()

    func loadRecipeDetails(id: Int) async {
        isLoading = true
        errorMessage = nil
        recipeDetail = nil
        recipeVideo = nil

        do {
            let detail = try await apiService.fetchRecipeDetails(id: id)
            self.recipeDetail = detail
            isLoading = false
            await loadRecipeVideo(query: detail.title)

        } catch {
            errorMessage = "Failed to load recipe details. Please go back and try again."
            isLoading = false
            isLoadingVideo = false
        }
    }

    func loadRecipeVideo(query: String) async {
        guard !query.isEmpty else { return }

        isLoadingVideo = true


        do {
            self.recipeVideo = try await apiService.fetchRecipeVideo(query: query)
            if recipeVideo == nil {
                print("DEBUG: No video found for query: \(query)")
            } else {
                 print("DEBUG: Found video: \(recipeVideo!.title)")
            }
        } catch {
            if self.recipeDetail != nil {
                 print("DEBUG: Failed to load recipe video: \(error.localizedDescription)")
            }
             self.recipeVideo = nil
        }
        isLoadingVideo = false
    }
}
