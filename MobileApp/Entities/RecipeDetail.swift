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
    let summary: String
    let extendedIngredients: [Ingredient]
    let analyzedInstructions: [Instruction]
    let sourceUrl: String?
    let readyInMinutes: Int?
    let aggregateLikes: Int?
}

struct Ingredient: Codable, Identifiable {
    var id = UUID()
    let apiId: Int
    let original: String
    let name: String?
    let amount: Double?
    let unit: String?
    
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
