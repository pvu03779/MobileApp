//
//  SpoonacularAPIService.swift
//  MobileApp
//
//  Created by Bach Viet on 11/10/2025.
//

import Foundation

struct SpoonacularRecipe: Codable, Identifiable {
    let id: Int
    let title: String
    let image: String?
    let summary: String?
}

// For the /random endpoint
struct SpoonacularResponse: Codable {
    let recipes: [SpoonacularRecipe]
}

// For the /complexSearch endpoint
struct SpoonacularSearchResponse: Codable {
    let results: [SpoonacularRecipe]
}

struct SpoonacularVideoResponse: Codable {
    let videos: [SpoonacularVideo]
    let totalResults: Int
}

struct SpoonacularVideo: Codable, Identifiable {
    // Use youTubeId as the primary identifier if available
    var id: String { youTubeId }
    let title: String
    let length: Int? // Optional, in seconds
    let rating: Double?
    let shortTitle: String?
    let thumbnail: String?
    let views: Int?
    let youTubeId: String
}

enum NetworkError: Error {
    case badURL
    case requestFailed
    case decodingError
    case unknown
}


// MARK: - API Service Class

class SpoonacularAPIService {
    private let apiKey = "5e0356f3b7bd454886811a57765cecf9"
    
    func searchRecipes(query: String) async throws -> [SpoonacularRecipe] {
        var components = URLComponents(string: "https://api.spoonacular.com/recipes/complexSearch")
        components?.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "apiKey", value: apiKey)
        ]
        
        guard let url = components?.url else {
            throw NetworkError.badURL
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoder = JSONDecoder()
            let searchResponse = try decoder.decode(SpoonacularSearchResponse.self, from: data)
            return searchResponse.results
            
        } catch {
            print("DEBUG: Search decoding failed. Error: \(error)")
            if error is DecodingError {
                throw NetworkError.decodingError
            } else {
                throw NetworkError.requestFailed
            }
        }
    }
    
    func fetchRandomRecipes(count: Int) async throws -> [SpoonacularRecipe] {
        var components = URLComponents(string: "https://api.spoonacular.com/recipes/random")
        components?.queryItems = [
            URLQueryItem(name: "number", value: String(count)),
            URLQueryItem(name: "apiKey", value: apiKey)
        ]
        
        guard let url = components?.url else {
            throw NetworkError.badURL
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            
            let decoder = JSONDecoder()
            // Use the correct response struct for this endpoint
            let recipeResponse = try decoder.decode(SpoonacularResponse.self, from: data)
            return recipeResponse.recipes
            
        } catch {
            print("DEBUG: Decoding failed. Error: \(error)")
            throw NetworkError.decodingError
        }
    }
    
    func fetchRecipeDetails(id: Int) async throws -> RecipeDetail {
        let urlString = "https://api.spoonacular.com/recipes/\(id)/information"
        
        var components = URLComponents(string: urlString)
        components?.queryItems = [
            URLQueryItem(name: "apiKey", value: apiKey)
        ]
        
        guard let url = components?.url else {
            throw NetworkError.badURL
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoder = JSONDecoder()
            let recipeDetail = try decoder.decode(RecipeDetail.self, from: data)
            return recipeDetail
            
        } catch {
            print("DEBUG: Fetching details failed. Error: \(error)")
            throw NetworkError.decodingError
        }
    }
    
    func fetchRecipeVideo(query: String) async throws -> SpoonacularVideo? {
        var components = URLComponents(string: "https://api.spoonacular.com/food/videos/search")
        components?.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "number", value: "1"), // Fetch only the top result
            URLQueryItem(name: "apiKey", value: apiKey)
        ]
        
        guard let url = components?.url else {
            throw NetworkError.badURL
        }
        
        print("DEBUG: Fetching video with URL: \(url.absoluteString)") // Debugging
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
                print("DEBUG: Video API Request Failed with status code: \(httpResponse.statusCode)")
                // You might want to decode an error structure here if the API provides one
                throw NetworkError.requestFailed
            }
            
            let decoder = JSONDecoder()
            let videoResponse = try decoder.decode(SpoonacularVideoResponse.self, from: data)
            
            // Return the first video if available
            return videoResponse.videos.first
            
        } catch {
            print("DEBUG: Fetching/Decoding video failed. Error: \(error)")
            if error is DecodingError {
                throw NetworkError.decodingError
            } else {
                throw NetworkError.requestFailed
            }
        }
    }
}
