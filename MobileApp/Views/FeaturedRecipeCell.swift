import UIKit

class FeaturedRecipeCell: UICollectionViewCell {
    
    @IBOutlet weak var recipeImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        recipeImageView.layer.cornerRadius = 10
    }

    func configure(with recipe: SpoonacularRecipe) {
        titleLabel.text = recipe.title
        if let imageUrl = recipe.image {
            recipeImageView.loadImage(fromURL: imageUrl)
        }
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        recipeImageView.image = nil
        titleLabel.text = nil
    }
}
