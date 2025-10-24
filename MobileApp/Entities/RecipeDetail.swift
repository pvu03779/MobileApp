//
//  RecipeDetail.swift
//  MobileApp
//
//  Created by Bach Viet on 12/10/2025.
//

import Foundation

struct RecipeDetail: Codable, Identifiable {
    let id: Int
    let title: String
    let image: String?
    let summary: String // Can be used for subtitle if needed
    let extendedIngredients: [Ingredient]
    let analyzedInstructions: [Instruction]
    let sourceUrl: String?
    
    // New properties based on design
    let readyInMinutes: Int?
    let aggregateLikes: Int? // Use this to infer rating/popularity
    // let instructions: String? // Alternative if analyzedInstructions is empty
    // let sourceName: String? // Could also be useful
    // let creditsText: String? // Similar to sourceName
}

// ... (Ingredient, Instruction, Step, StepLength structs remain the same) ...
struct Ingredient: Codable, Identifiable { // Ensure it's Identifiable if used in lists
    var id = UUID() // Use UUID for local ID if apiId might not be unique across lists
    let apiId: Int
    let original: String // Contains the full ingredient string e.g., "1 clove garlic, minced"
    let name: String? // Sometimes available, e.g., "garlic"
    let amount: Double?
    let unit: String?

    // Map apiId to id for Codable if necessary
     private enum CodingKeys: String, CodingKey {
         case apiId = "id"
         case original, name, amount, unit
     }
}


struct Instruction: Codable {
    let steps: [Step]
}

struct Step: Codable, Hashable {
    let number: Int
    let step: String
    let length: StepLength?

    var lengthInMinutes: Int? {
        guard let length = length, length.unit.lowercased() == "minutes" else {
            return nil
        }
        return length.number
    }
}

struct StepLength: Codable, Hashable {
    let number: Int
    let unit: String
}
