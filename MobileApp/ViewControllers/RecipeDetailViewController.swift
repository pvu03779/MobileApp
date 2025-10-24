import UIKit
import Combine
import AVKit
import WebKit
import SafariServices

class RecipeDetailViewController: UIViewController {
    
    var recipeId: Int!
    private let viewModel = RecipeDetailViewModel()
    private let shoppingListManager = ShoppingListManager.shared
    private let profileManager = ProfileManager.shared
    private var favoriteButton: UIBarButtonItem!
    private var cancellables = Set<AnyCancellable>()
    
    @IBOutlet weak var recipeImageView: UIImageView!
    @IBOutlet weak var playVideoButton: UIButton!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var infoRowStackView: UIStackView!
    @IBOutlet weak var timerIcon: UIImageView!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var difficultyIcon: UIImageView!
    @IBOutlet weak var difficultyLabel: UILabel!
    @IBOutlet weak var ratingLabel: UILabel!
    @IBOutlet weak var ingredientsHeaderLabel: UILabel!
    @IBOutlet weak var ingredientsContainerView: UIView!
    @IBOutlet weak var ingredientsStackView: UIStackView!
    @IBOutlet weak var cookingButton: UIButton!
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet weak var errorLabel: UILabel!
    
    private var playerViewController: AVPlayerViewController?
    private var webView: WKWebView?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupInitialState()
        setupFavoriteButton()
        setupBindings()
        Task {
            await viewModel.loadRecipeDetails(id: recipeId)
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        playVideoButton.layer.cornerRadius = playVideoButton.bounds.width / 2
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        cleanupVideoPlayer()
    }
    
    // MARK: - Setup
    private func setupInitialState() {
        self.title = "Recipe Details"
        
        recipeImageView.image = nil
        playVideoButton.isHidden = true
        titleLabel.text = ""
        subtitleLabel.text = ""
        infoRowStackView.isHidden = true
        ingredientsHeaderLabel.isHidden = true
        ingredientsContainerView.isHidden = true
        cookingButton.isHidden = true
        errorLabel.isHidden = true
        
        activityIndicator.startAnimating()
        
        recipeImageView.contentMode = .scaleAspectFill
        recipeImageView.clipsToBounds = true
        ingredientsStackView.axis = .vertical
        ingredientsStackView.spacing = 8
    }
    
    private func setupFavoriteButton() {
        favoriteButton = UIBarButtonItem(image: UIImage(systemName: "heart"),
                                         style: .plain,
                                         target: self,
                                         action: #selector(favoriteButtonTapped))
        favoriteButton.tintColor = .systemOrange
        navigationItem.rightBarButtonItem = favoriteButton
    }
    
    private func updateFavoriteButtonState() {
        let isSaved = profileManager.isRecipeSaved(id: self.recipeId)
        let iconName = isSaved ? "heart.fill" : "heart"
        favoriteButton.image = UIImage(systemName: iconName)
    }
    
    @objc private func favoriteButtonTapped() {
        if profileManager.isRecipeSaved(id: self.recipeId) {
            profileManager.removeFavoriteRecipe(id: self.recipeId)
        } else {
            profileManager.saveFavoriteRecipe(id: self.recipeId)
        }
    }
    
    private func setupBindings() {
        viewModel.$recipeDetail
            .receive(on: DispatchQueue.main)
            .sink { [weak self] detail in
                guard let self = self, let recipeDetail = detail else { return }
                self.activityIndicator.stopAnimating()
                self.view.isHidden = false
                self.populateUI(with: recipeDetail)
                
                self.updateFavoriteButtonState()
            }
            .store(in: &cancellables)
        
        viewModel.$recipeVideo
            .receive(on: DispatchQueue.main)
            .sink { [weak self] video in
                guard let self = self else { return }
                let shouldShowPlayButton = !(video?.youTubeId.isEmpty ?? true)
                self.playVideoButton.isHidden = !shouldShowPlayButton
                print("Video available: \(shouldShowPlayButton)")
                
                if !shouldShowPlayButton {
                    self.removeWebView()
                }
            }
            .store(in: &cancellables)
        
        viewModel.$errorMessage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                if let message = message {
                    self?.activityIndicator.stopAnimating()
                    self?.errorLabel.text = message
                    self?.errorLabel.isHidden = false
                    self?.cleanupVideoPlayer()
                } else {
                    self?.errorLabel.isHidden = true
                }
            }
            .store(in: &cancellables)
        
        shoppingListManager.$shoppingListGroups
            .receive(on: DispatchQueue.main)
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                if self?.isViewLoaded ?? false, let detail = self?.viewModel.recipeDetail {
                    print("Shopping list changed, updating ingredient rows.")
                    self?.populateIngredients(with: detail.extendedIngredients, from: detail)
                }
            }
            .store(in: &cancellables)
        
        
        profileManager.$savedRecipes
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateFavoriteButtonState()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - UI Population
    private func populateUI(with recipe: RecipeDetail) {
        recipeImageView.isHidden = false
        titleLabel.isHidden = false
        subtitleLabel.isHidden = false
        infoRowStackView.isHidden = false
        ingredientsHeaderLabel.isHidden = false
        ingredientsContainerView.isHidden = false
        cookingButton.isHidden = false
        
        recipeImageView.image = UIImage(systemName: "photo")
        if let imageUrl = recipe.image {
            recipeImageView.loadImage(fromURL: imageUrl)
        }
        
        if let video = viewModel.recipeVideo, !video.youTubeId.isEmpty {
            playVideoButton.isHidden = false
        }
        
        titleLabel.text = recipe.title
        subtitleLabel.text = recipe.summary.convertHTMLToString() ?? "No description available."
        populateInfoRow(time: recipe.readyInMinutes, likes: recipe.aggregateLikes)
        ingredientsHeaderLabel.text = "Ingredients Needed"
        populateIngredients(with: recipe.extendedIngredients, from: recipe)
        
        cookingButton.removeTarget(nil, action: nil, for: .allEvents)
        cookingButton.addAction(UIAction { [weak self] _ in
            self?.navigateToCookingView(for: recipe)
        }, for: .touchUpInside)
        var cookBtnConfig = cookingButton.configuration ?? UIButton.Configuration.filled()
        cookBtnConfig.title = "Start Cooking"
        cookingButton.tintColor = .systemOrange
        cookingButton.configuration = cookBtnConfig
    }
    
    private func populateInfoRow(time: Int?, likes: Int?) {
        if let time = time {
            timeLabel.text = "\(time) mins"
            timerIcon.isHidden = false
            timeLabel.isHidden = false
        } else {
            timerIcon.isHidden = true
            timeLabel.isHidden = true
        }
        
        difficultyLabel.text = "Medium"
        difficultyIcon.image = UIImage(systemName: "flame.fill")
        difficultyIcon.isHidden = false
        difficultyLabel.isHidden = false
        
        if let likes = likes {
            ratingLabel.text = likesToStars(likes)
            ratingLabel.isHidden = false
        } else {
            ratingLabel.isHidden = true
        }
        
        infoRowStackView.isHidden = (time == nil && likes == nil)
    }
    
    private func likesToStars(_ likes: Int) -> String {
        switch likes {
        case 0..<20: return "★☆☆☆☆"
        case 20..<100: return "★★☆☆☆"
        case 100..<500: return "★★★☆☆"
        case 500..<2000: return "★★★★☆"
        default: return "★★★★★"
        }
    }
    
    
    private func populateIngredients(with ingredients: [Ingredient], from recipe: RecipeDetail) {
        for arrangedSubview in ingredientsStackView.arrangedSubviews {
            ingredientsStackView.removeArrangedSubview(arrangedSubview)
            arrangedSubview.removeFromSuperview()
        }
        for ingredient in ingredients {
            let ingredientRow = createIngredientRow(for: ingredient, from: recipe)
            ingredientsStackView.addArrangedSubview(ingredientRow)
        }
    }
    
    private func createIngredientRow(for ingredient: Ingredient, from recipe: RecipeDetail) -> UIView {
        
        let nameLabel = UILabel()
        let addButton = UIButton(type: .system)
        
        nameLabel.text = ingredient.original.capitalized
        nameLabel.numberOfLines = 0
        nameLabel.font = .systemFont(ofSize: 16)
        nameLabel.setContentHuggingPriority(.defaultLow, for: .horizontal) // Allow label to wrap width
        nameLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        addButton.setContentHuggingPriority(.defaultHigh, for: .horizontal) // Keep button size
        addButton.setContentCompressionResistancePriority(.required, for: .horizontal) // Don't shrink button
        
        let isAdded = shoppingListManager.isIngredientAdded(id: ingredient.apiId, from: recipe.id)
        if isAdded {
            addButton.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
            addButton.tintColor = .systemGray
            addButton.isEnabled = false
        } else {
            addButton.setImage(UIImage(systemName: "plus.circle.fill"), for: .normal)
            addButton.tintColor = .systemOrange
            addButton.isEnabled = true
        }
    
        addButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        addButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        addButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            if !self.shoppingListManager.isIngredientAdded(id: ingredient.apiId, from: recipe.id) {
                print("Adding ingredient: \(ingredient.original)")
                self.shoppingListManager.add(ingredient: ingredient, from: recipe)
            }
        }, for: .touchUpInside)
        
        let rowStack = UIStackView(arrangedSubviews: [nameLabel, addButton])
        rowStack.axis = .horizontal
        rowStack.spacing = 8
        rowStack.alignment = .center
        
        return rowStack
    }
    
    @IBAction func playButtonTapped(_ sender: UIButton) {
        print("Play button tapped!")
        guard let video = viewModel.recipeVideo, !video.youTubeId.isEmpty else {
            print("No YouTube ID available.")
            if let sourceUrlString = viewModel.recipeDetail?.sourceUrl, let url = URL(string: sourceUrlString) {
                print("Attempting to open source URL in Safari: \(url)")
                presentSafariViewController(url: url)
            } else {
                print("No source URL available either.")
                let alert = UIAlertController(title: "Video Unavailable", message: "Could not find a video or source link for this recipe.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                present(alert, animated: true)
            }
            return
        }
        presentVideoPlayer(youTubeId: video.youTubeId)
    }
    
    private func presentVideoPlayer(youTubeId: String) {
        cleanupVideoPlayer()
        
        print("Presenting WebView for YouTube ID: \(youTubeId)")
        
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.allowsInlineMediaPlayback = true
        webConfiguration.mediaTypesRequiringUserActionForPlayback = []
        
        let tempWebView = WKWebView(frame: .zero, configuration: webConfiguration)
        tempWebView.navigationDelegate = self
        
        guard let embedURL = URL(string: "https://www.youtube.com/embed/\(youTubeId)?playsinline=1&autoplay=1") else {
            print("Could not create embed URL")
            return
        }
        
        let videoVC = UIViewController()
        tempWebView.translatesAutoresizingMaskIntoConstraints = false
        videoVC.view.addSubview(tempWebView)
        
        NSLayoutConstraint.activate([
            tempWebView.topAnchor.constraint(equalTo: videoVC.view.topAnchor),
            tempWebView.leadingAnchor.constraint(equalTo: videoVC.view.leadingAnchor),
            tempWebView.bottomAnchor.constraint(equalTo: videoVC.view.bottomAnchor),
            tempWebView.trailingAnchor.constraint(equalTo: videoVC.view.trailingAnchor)
        ])
        
        self.webView = tempWebView
        
        print("Loading URL: \(embedURL.absoluteString)")
        let request = URLRequest(url: embedURL)
        webView?.load(request)
        
        videoVC.modalPresentationStyle = .automatic
        present(videoVC, animated: true)
    }
    
    private func presentSafariViewController(url: URL) {
        guard ["http", "https"].contains(url.scheme?.lowercased()) else {
            print("Cannot open URL scheme: \(url.scheme ?? "nil")")
            let alert = UIAlertController(title: "Cannot Open Link", message: "The provided link cannot be opened.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        let safariVC = SFSafariViewController(url: url)
        present(safariVC, animated: true, completion: nil)
    }
    
    private func removeWebView() {
        webView?.parentViewController?.dismiss(animated: false, completion: nil)
        
        webView?.stopLoading()
        webView?.removeFromSuperview()
        webView = nil
        print("WebView removed.")
        playVideoButton.isHidden = (viewModel.recipeVideo == nil || viewModel.recipeVideo?.youTubeId.isEmpty == true)
    }
    
    private func cleanupVideoPlayer() {
        removeWebView()
        playerViewController?.player?.pause()
        playerViewController = nil
        print("Video player cleaned up.")
    }
    
    // MARK: - Navigation
    private func navigateToCookingView(for recipe: RecipeDetail) {
        guard let steps = recipe.analyzedInstructions.first?.steps, !steps.isEmpty else {
            let alert = UIAlertController(title: "No Steps", message: "Sorry, cooking instructions aren't available for this recipe.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        guard let cookingVC = storyboard?.instantiateViewController(withIdentifier: "InteractiveCookingViewController") as? InteractiveCookingViewController else {
            return
        }
        cookingVC.steps = steps
        cookingVC.recipe = recipe
        navigationController?.pushViewController(cookingVC, animated: true)
    }
    
}

// MARK: - WKNavigationDelegate (Optional for Debugging)
extension RecipeDetailViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        print("Modal WebView did finish loading content.")
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("Modal WebView failed to load: \(error.localizedDescription)")
        webView.parentViewController?.dismiss(animated: true)
        cleanupVideoPlayer()
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        print("Modal WebView failed provisional navigation: \(error.localizedDescription)")
        webView.parentViewController?.dismiss(animated: true)
        cleanupVideoPlayer()
    }
}

extension UIView {
    var parentViewController: UIViewController? {
        var parentResponder: UIResponder? = self
        while parentResponder != nil {
            parentResponder = parentResponder?.next
            if let viewController = parentResponder as? UIViewController {
                return viewController
            }
        }
        return nil
    }
}


extension String {
    func convertHTMLToString() -> String? {
        guard let data = self.data(using: .utf8) else { return nil }
        do {
            let attributedString = try NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil)
            return attributedString.string
        } catch {
            print("Error converting HTML to String: \(error)")
            return nil
        }
    }
}
