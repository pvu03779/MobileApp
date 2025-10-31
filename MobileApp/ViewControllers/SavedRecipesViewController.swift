//
//  SavedRecipesViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 16/10/2025.
//

import UIKit

class SavedRecipesViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    @IBOutlet weak var tableView: UITableView!
    private var savedRecipes: [RecipeDetail] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 100
    }
    
    func update(with recipes: [RecipeDetail]) {
        self.savedRecipes = recipes
        tableView.reloadData()
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return savedRecipes.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SearchResultCell", for: indexPath) as! SearchResultTableViewCell
        let recipeDetail = savedRecipes[indexPath.item]
        let recipeStub = SpoonacularRecipe(id: recipeDetail.id,
                                           title: recipeDetail.title,
                                           image: recipeDetail.image,
                                           summary: recipeDetail.summary)
        
        cell.configure(with: recipeStub)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let recipe = savedRecipes[indexPath.item]
        
        guard let detailVC = storyboard?.instantiateViewController(withIdentifier: "RecipeDetailViewController") as? RecipeDetailViewController else {
            return
        }
        
        detailVC.recipeId = recipe.id
        
        self.parent?.navigationController?.pushViewController(detailVC, animated: true)
    }
}
