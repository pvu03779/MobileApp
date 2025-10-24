//
//  ShoppingListManager.swift
//  MobileApp
//
//  Created by Bach Viet on 12/10/2025.
//

import Foundation
import Combine

struct ShoppingListItem: Identifiable, Codable {
    let id: Int
    let name: String
    var isCompleted: Bool = false
}

struct ShoppingListGroup: Identifiable, Codable {
    let id: Int
    let recipeTitle: String
    var items: [ShoppingListItem]
}

@MainActor
class ShoppingListManager: ObservableObject {
    @Published var shoppingListGroups: [ShoppingListGroup] = []
    static let shared = ShoppingListManager()
    
    private let userDefaultsKey = "shoppingListGroupsData"
    
    private init() {
        loadShoppingList()
    }
    
    // MARK: - Persistence (UserDefaults)
    
    private func saveShoppingList() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(shoppingListGroups)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
            print("ShoppingListManager: Saved \(shoppingListGroups.count) groups to UserDefaults.") // Debugging
        } catch {
            print("Error encoding shopping list groups: \(error)")
        }
    }
    
    func loadShoppingList() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey) else {
            print("ShoppingListManager: No data found in UserDefaults for key \(userDefaultsKey).") // Debugging
            self.shoppingListGroups = [] // Start with empty list if nothing saved
            return
        }
        
        do {
            let decoder = JSONDecoder()
            self.shoppingListGroups = try decoder.decode([ShoppingListGroup].self, from: data)
            print("ShoppingListManager: Loaded \(shoppingListGroups.count) groups from UserDefaults.") // Debugging
        } catch {
            print("Error decoding shopping list groups: \(error)")
            self.shoppingListGroups = [] // Reset to empty on error
        }
    }
    
    func add(ingredient: Ingredient, from recipe: RecipeDetail) {
        let newItem = ShoppingListItem(id: ingredient.apiId, name: ingredient.original)
        
        // Check if the group for this recipe already exists
        if let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == recipe.id }) {
            // Check if the item already exists in that group (shouldn't happen if UI is correct, but good safety check)
            if !shoppingListGroups[groupIndex].items.contains(where: { $0.id == newItem.id }) {
                shoppingListGroups[groupIndex].items.append(newItem)
                print("ShoppingListManager: Added item '\(newItem.name)' to existing group '\(recipe.title)'.") // Debugging
            } else {
                print("ShoppingListManager: Item '\(newItem.name)' already exists in group '\(recipe.title)'.") // Debugging
            }
        } else {
            // Create a new group if it doesn't exist
            let newGroup = ShoppingListGroup(id: recipe.id, recipeTitle: recipe.title, items: [newItem])
            shoppingListGroups.append(newGroup)
            print("ShoppingListManager: Created new group '\(recipe.title)' and added item '\(newItem.name)'.") // Debugging
        }
        
        saveShoppingList() // Save changes to UserDefaults
    }
    
    func remove(ingredientId: Int, from recipeId: Int) {
        print("ShoppingListManager: Attempting to remove item ID \(ingredientId) from recipe ID \(recipeId).") // Debugging
        // Find the group index
        if let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == recipeId }) {
            // Remove the item from the group's items array
            shoppingListGroups[groupIndex].items.removeAll { $0.id == ingredientId }
            print("ShoppingListManager: Removed item ID \(ingredientId) from group '\(shoppingListGroups[groupIndex].recipeTitle)'.") // Debugging
            
            // If the group becomes empty after removing the item, remove the group itself
            if shoppingListGroups[groupIndex].items.isEmpty {
                print("ShoppingListManager: Group '\(shoppingListGroups[groupIndex].recipeTitle)' is now empty, removing group.") // Debugging
                shoppingListGroups.remove(at: groupIndex)
            }
            
            saveShoppingList() // Save changes
        } else {
            print("ShoppingListManager: Could not find group with recipe ID \(recipeId) to remove item from.") // Debugging
        }
    }
    
    func toggleCompleted(for item: ShoppingListItem, in group: ShoppingListGroup) {
        print("ShoppingListManager: Toggling completion for item ID \(item.id) in group ID \(group.id).") // Debugging
        // Find the group index
        guard let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == group.id }) else { return }
        // Find the item index within that group
        guard let itemIndex = shoppingListGroups[groupIndex].items.firstIndex(where: { $0.id == item.id }) else { return }
        
        // Toggle the isCompleted status
        shoppingListGroups[groupIndex].items[itemIndex].isCompleted.toggle()
        print("ShoppingListManager: Item '\(shoppingListGroups[groupIndex].items[itemIndex].name)' is now completed: \(shoppingListGroups[groupIndex].items[itemIndex].isCompleted).") // Debugging
        
        saveShoppingList() // Save changes
    }
    
    // MARK: - Helper Method
    
    func isIngredientAdded(id: Int, from recipeId: Int) -> Bool {
        guard let group = shoppingListGroups.first(where: { $0.id == recipeId }) else { return false }
        return group.items.contains(where: { $0.id == id })
    }
    
    // Method to clear the list (e.g., on logout)
    func clearShoppingList() {
        shoppingListGroups = []
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        print("ShoppingListManager: Cleared shopping list and removed from UserDefaults.") // Debugging
    }
    
    func removeGroup(recipeId: Int) {
        print("ShoppingListManager: Attempting to remove group for recipe ID \(recipeId).")
        if let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == recipeId }) {
            shoppingListGroups.remove(at: groupIndex)
            print("ShoppingListManager: Removed group for recipe ID \(recipeId).")
            saveShoppingList() // Save changes to UserDefaults
        } else {
            print("ShoppingListManager: Could not find group with recipe ID \(recipeId) to remove.")
        }
    }
}
