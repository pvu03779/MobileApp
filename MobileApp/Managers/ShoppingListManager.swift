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
    
    private func saveShoppingList() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(shoppingListGroups)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
            print("ShoppingListManager: Saved \(shoppingListGroups.count) groups to UserDefaults.") // Debugging
        } catch {
        }
    }
    
    func loadShoppingList() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey) else {
            print("ShoppingListManager: loadShoppingList \(userDefaultsKey).")
            self.shoppingListGroups = []
            return
        }
        
        do {
            let decoder = JSONDecoder()
            self.shoppingListGroups = try decoder.decode([ShoppingListGroup].self, from: data)
            print("ShoppingListManager: Loaded \(shoppingListGroups.count) groups from UserDefaults.")
        } catch {
            self.shoppingListGroups = []
        }
    }
    
    func add(ingredient: Ingredient, from recipe: RecipeDetail) {
        let newItem = ShoppingListItem(id: ingredient.apiId, name: ingredient.original)
        
        if let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == recipe.id }) {
            if !shoppingListGroups[groupIndex].items.contains(where: { $0.id == newItem.id }) {
                shoppingListGroups[groupIndex].items.append(newItem)
                print("ShoppingListManager: Added item '\(newItem.name)'.")
            } else {
                print("ShoppingListManager: Item '\(newItem.name)'.")
            }
        } else {
            let newGroup = ShoppingListGroup(id: recipe.id, recipeTitle: recipe.title, items: [newItem])
            shoppingListGroups.append(newGroup)
            print("ShoppingListManager: Created new group '\(recipe.title)' and added item '\(newItem.name)'.")
        }
        
        saveShoppingList()
    }
    
    func remove(ingredientId: Int, from recipeId: Int) {
        print("ShoppingListManager: Attempting to remove item ID \(ingredientId) from recipe ID \(recipeId).")
        if let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == recipeId }) {
            shoppingListGroups[groupIndex].items.removeAll { $0.id == ingredientId }
            print("ShoppingListManager: Removed item ID \(ingredientId) from group '\(shoppingListGroups[groupIndex].recipeTitle)'.")
            if shoppingListGroups[groupIndex].items.isEmpty {
                print("ShoppingListManager: Group '\(shoppingListGroups[groupIndex].recipeTitle)' is now empty, removing group.")
                shoppingListGroups.remove(at: groupIndex)
            }
            
            saveShoppingList()
        }
    }
    
    func toggleCompleted(for item: ShoppingListItem, in group: ShoppingListGroup) {
        guard let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == group.id }) else { return }
        guard let itemIndex = shoppingListGroups[groupIndex].items.firstIndex(where: { $0.id == item.id }) else { return }
        shoppingListGroups[groupIndex].items[itemIndex].isCompleted.toggle()
        print("ShoppingListManager: Item '\(shoppingListGroups[groupIndex].items[itemIndex].name)' is now completed: \(shoppingListGroups[groupIndex].items[itemIndex].isCompleted).")
        
        saveShoppingList()
    }
    
    func isIngredientAdded(id: Int, from recipeId: Int) -> Bool {
        guard let group = shoppingListGroups.first(where: { $0.id == recipeId }) else { return false }
        return group.items.contains(where: { $0.id == id })
    }
    
    func clearShoppingList() {
        shoppingListGroups = []
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        print("ShoppingListManager: Cleared shopping list and removed from UserDefaults.")
    }
    
    func removeGroup(recipeId: Int) {
        print("ShoppingListManager: Attempting to remove group for recipe ID \(recipeId).")
        if let groupIndex = shoppingListGroups.firstIndex(where: { $0.id == recipeId }) {
            shoppingListGroups.remove(at: groupIndex)
            print("ShoppingListManager: Removed group for recipe ID \(recipeId).")
            saveShoppingList()
        } else {
            print("ShoppingListManager: Could not find group with recipe ID \(recipeId) to remove.")
        }
    }
}
