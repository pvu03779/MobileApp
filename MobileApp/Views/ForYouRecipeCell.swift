import UIKit

class ForYouRecipeCell: UICollectionViewCell {
    @IBOutlet weak var recipeImageView: UIImageView!
    @IBOutlet weak var ratingLabel: UILabel!
    @IBOutlet weak var titleLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        contentView.layer.cornerRadius = 10
        contentView.layer.masksToBounds = true
    }

    func configure(with recipe: SpoonacularRecipe) {
        titleLabel.text = recipe.title
        ratingLabel.text = "★★★★☆"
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
