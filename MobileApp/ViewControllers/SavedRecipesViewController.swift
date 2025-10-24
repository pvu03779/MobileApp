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
    
    // MARK: - UITableViewDataSource
    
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
    
    // MARK: - UITableViewDelegate
    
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

class ProfileGridSavedCell: UICollectionViewCell {
    @IBOutlet weak var imageViewTest: UIImageView!

    private var imageLoadingTask: URLSessionDataTask?

    override func prepareForReuse() {
        super.prepareForReuse()
        imageLoadingTask?.cancel()
        imageViewTest.image = nil
    }

    func configure(with creation: Creation) {
        imageViewTest.image = UIImage(systemName: "photo.artframe")
    }

    func configure(with recipe: RecipeDetail) {
        if let imageUrl = recipe.image {
            imageLoadingTask = imageViewTest.loadImage(fromURL: imageUrl)
        }
    }
}
