import UIKit
import Combine
import AVKit // Keep for video playback
import WebKit // Keep for YouTube playback if needed
import SafariServices

class RecipeDetailViewController: UIViewController {
    
    // MARK: - Properties
    var recipeId: Int!
    private let viewModel = RecipeDetailViewModel()
    private let shoppingListManager = ShoppingListManager.shared
    private let profileManager = ProfileManager.shared
    private var favoriteButton: UIBarButtonItem!
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - NEW Outlets (Connect these in Storyboard)
    @IBOutlet weak var recipeImageView: UIImageView!
    @IBOutlet weak var playVideoButton: UIButton!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel! // For the text below title
    @IBOutlet weak var infoRowStackView: UIStackView! // Container for time/diff/rating
    @IBOutlet weak var timerIcon: UIImageView!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var difficultyIcon: UIImageView!
    @IBOutlet weak var difficultyLabel: UILabel!
    @IBOutlet weak var ratingLabel: UILabel!
    @IBOutlet weak var ingredientsHeaderLabel: UILabel!
    @IBOutlet weak var ingredientsContainerView: UIView! // The rounded background view
    @IBOutlet weak var ingredientsStackView: UIStackView! // Vertical stack INSIDE container
    @IBOutlet weak var cookingButton: UIButton!
    
    // Outlets for loading/error states
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet weak var errorLabel: UILabel!
    
    // Video Player Properties (Using AVPlayerViewController for simplicity if direct link)
    private var playerViewController: AVPlayerViewController?
    private var webView: WKWebView? // Keep for YouTube fallback
    
    // MARK: - Lifecycle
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
        // Ensure play button remains circular after layout
        playVideoButton.layer.cornerRadius = playVideoButton.bounds.width / 2
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        cleanupVideoPlayer() // Clean up player when view disappears
    }
    
    // MARK: - Setup
    private func setupInitialState() {
        self.title = "Recipe Details" // Standard title
        
        // Hide dynamic content initially
        recipeImageView.image = nil // Clear image
        playVideoButton.isHidden = true
        titleLabel.text = ""
        subtitleLabel.text = ""
        infoRowStackView.isHidden = true
        ingredientsHeaderLabel.isHidden = true
        ingredientsContainerView.isHidden = true
        cookingButton.isHidden = true
        errorLabel.isHidden = true
        
        // Start loading indicator
        activityIndicator.startAnimating()
        
        // Static styling (mostly done in storyboard now)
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
                // Determine if button should be shown (video exists and has a non-empty ID)
                let shouldShowPlayButton = !(video?.youTubeId.isEmpty ?? true)
                // Set the button's hidden state based on the result
                self.playVideoButton.isHidden = !shouldShowPlayButton
                print("Video available: \(shouldShowPlayButton)") // Debug log
                
                // If video becomes unavailable later, clean up player
                if !shouldShowPlayButton { // Or simply: if video == nil
                    self.removeWebView()
                    // videoContainerView is hidden within removeWebView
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
        
        // Update ingredient buttons when shopping list changes
        shoppingListManager.$shoppingListGroups
            .receive(on: DispatchQueue.main)
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                // Only update if view is loaded and recipe exists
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
        // Make sure elements are visible
        recipeImageView.isHidden = false
        titleLabel.isHidden = false
        subtitleLabel.isHidden = false
        infoRowStackView.isHidden = false
        ingredientsHeaderLabel.isHidden = false
        ingredientsContainerView.isHidden = false
        cookingButton.isHidden = false
        
        // Populate Image
        recipeImageView.image = UIImage(systemName: "photo")
        if let imageUrl = recipe.image {
            recipeImageView.loadImage(fromURL: imageUrl)
        }
        
        if let video = viewModel.recipeVideo, !video.youTubeId.isEmpty {
            playVideoButton.isHidden = false
        }
        
        // Populate Text Labels
        titleLabel.text = recipe.title
        // Use summary for subtitle (or other field if preferred)
        // Clean up HTML from summary
        subtitleLabel.text = recipe.summary.convertHTMLToString() ?? "No description available."
        
        // Populate Info Row
        populateInfoRow(time: recipe.readyInMinutes, likes: recipe.aggregateLikes)
        
        // Populate Ingredients
        ingredientsHeaderLabel.text = "Ingredients Needed" // Use English
        populateIngredients(with: recipe.extendedIngredients, from: recipe)
        
        // Configure Cooking Button (Action & Style)
        cookingButton.removeTarget(nil, action: nil, for: .allEvents)
        cookingButton.addAction(UIAction { [weak self] _ in
            self?.navigateToCookingView(for: recipe)
        }, for: .touchUpInside)
        // Styling is mostly set in storyboard
        var cookBtnConfig = cookingButton.configuration ?? UIButton.Configuration.filled()
        cookBtnConfig.title = "Start Cooking"
        cookingButton.tintColor = .systemOrange
        cookingButton.configuration = cookBtnConfig
    }
    
    private func populateInfoRow(time: Int?, likes: Int?) {
        if let time = time {
            timeLabel.text = "\(time) mins" // English
            timerIcon.isHidden = false
            timeLabel.isHidden = false
        } else {
            timerIcon.isHidden = true
            timeLabel.isHidden = true
        }
        
        // Difficulty - Placeholder or simple logic based on time/likes
        // Spoonacular doesn't provide a direct difficulty rating reliably.
        // We'll use a placeholder "Medium" for now.
        difficultyLabel.text = "Medium" // English placeholder
        difficultyIcon.image = UIImage(systemName: "flame.fill") // Assuming flame icon is always shown
        difficultyIcon.isHidden = false
        difficultyLabel.isHidden = false
        
        // Rating - Convert likes to stars (simple example)
        if let likes = likes {
            ratingLabel.text = likesToStars(likes)
            ratingLabel.isHidden = false
        } else {
            ratingLabel.isHidden = true
        }
        
        infoRowStackView.isHidden = (time == nil && likes == nil) // Hide whole row if no data
    }
    
    // Helper to convert likes to a star rating string (example logic)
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
        // Remove old rows
        for arrangedSubview in ingredientsStackView.arrangedSubviews {
            ingredientsStackView.removeArrangedSubview(arrangedSubview)
            arrangedSubview.removeFromSuperview()
        }
        // Add new rows
        for ingredient in ingredients {
            let ingredientRow = createIngredientRow(for: ingredient, from: recipe)
            ingredientsStackView.addArrangedSubview(ingredientRow)
        }
    }
    
    // MARK: - Ingredient Row Creation (Matches New Design)
    private func createIngredientRow(for ingredient: Ingredient, from recipe: RecipeDetail) -> UIView {
        
        let nameLabel = UILabel()
        let addButton = UIButton(type: .system)
        
        nameLabel.text = ingredient.original.capitalized // Capitalize for better look
        nameLabel.numberOfLines = 0 // Allow wrapping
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
        // Set minimum touch target size
        addButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        addButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        
        
        // --- Add Action ---
        addButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            if !self.shoppingListManager.isIngredientAdded(id: ingredient.apiId, from: recipe.id) {
                print("Adding ingredient: \(ingredient.original)")
                self.shoppingListManager.add(ingredient: ingredient, from: recipe)
            }
        }, for: .touchUpInside)
        
        // --- Assemble Row ---
        
        // Horizontal stack for text and button
        let rowStack = UIStackView(arrangedSubviews: [nameLabel, addButton])
        rowStack.axis = .horizontal
        rowStack.spacing = 8
        rowStack.alignment = .center // Vertically align text block and button
        
        return rowStack
    }
    
    // MARK: - Actions
    @IBAction func playButtonTapped(_ sender: UIButton) {
        print("Play button tapped!")
        guard let video = viewModel.recipeVideo, !video.youTubeId.isEmpty else {
            print("No YouTube ID available.")
            // Fallback: Try opening sourceUrl in Safari
            if let sourceUrlString = viewModel.recipeDetail?.sourceUrl, let url = URL(string: sourceUrlString) {
                print("Attempting to open source URL in Safari: \(url)")
                presentSafariViewController(url: url) // <-- Call the helper function
            } else {
                print("No source URL available either.")
                // Optionally show an alert to the user
                let alert = UIAlertController(title: "Video Unavailable", message: "Could not find a video or source link for this recipe.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                present(alert, animated: true)
            }
            return
        }
        presentVideoPlayer(youTubeId: video.youTubeId)
    }
    
    // MARK: - Video Playback Presentation
    private func presentVideoPlayer(youTubeId: String) {
        cleanupVideoPlayer() // Ensure any old player is gone
        
        print("Presenting WebView for YouTube ID: \(youTubeId)")
        
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.allowsInlineMediaPlayback = true
        webConfiguration.mediaTypesRequiringUserActionForPlayback = [] // Attempt to allow autoplay
        
        let tempWebView = WKWebView(frame: .zero, configuration: webConfiguration)
        tempWebView.navigationDelegate = self // For loading feedback/errors
        
        guard let embedURL = URL(string: "https://www.youtube.com/embed/\(youTubeId)?playsinline=1&autoplay=1") else { // Add autoplay=1
            print("Could not create embed URL")
            return
        }
        
        // Create a new View Controller to present modally
        let videoVC = UIViewController()
        tempWebView.translatesAutoresizingMaskIntoConstraints = false
        videoVC.view.addSubview(tempWebView)
        
        // Constrain webview to fill the modal view controller
        NSLayoutConstraint.activate([
            tempWebView.topAnchor.constraint(equalTo: videoVC.view.topAnchor),
            tempWebView.leadingAnchor.constraint(equalTo: videoVC.view.leadingAnchor),
            tempWebView.bottomAnchor.constraint(equalTo: videoVC.view.bottomAnchor),
            tempWebView.trailingAnchor.constraint(equalTo: videoVC.view.trailingAnchor)
        ])
        
        self.webView = tempWebView // Store reference
        
        print("Loading URL: \(embedURL.absoluteString)")
        let request = URLRequest(url: embedURL)
        webView?.load(request)
        
        // Present the view controller containing the webview
        videoVC.modalPresentationStyle = .automatic // Or .fullScreen, .pageSheet etc.
        present(videoVC, animated: true)
    }
    
    private func presentSafariViewController(url: URL) {
        // Check if the URL scheme is http or https before presenting
        guard ["http", "https"].contains(url.scheme?.lowercased()) else {
            print("Cannot open URL scheme: \(url.scheme ?? "nil")")
            // Optionally show an alert
            let alert = UIAlertController(title: "Cannot Open Link", message: "The provided link cannot be opened.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        let safariVC = SFSafariViewController(url: url)
        present(safariVC, animated: true, completion: nil)
    }
    
    private func removeWebView() {
        // Dismiss modal if webView is presented modally
        webView?.parentViewController?.dismiss(animated: false, completion: nil)
        
        webView?.stopLoading()
        webView?.removeFromSuperview()
        webView = nil
        print("WebView removed.")
        // Keep container hidden (assuming it was used before modal presentation)
        // videoContainerView?.isHidden = true // Remove if not using container view
        // Show play button again if video data still exists
        playVideoButton.isHidden = (viewModel.recipeVideo == nil || viewModel.recipeVideo?.youTubeId.isEmpty == true)
    }
    
    private func cleanupVideoPlayer() {
        removeWebView() // Consolidate cleanup logic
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
        // Dismiss the modal on failure?
        webView.parentViewController?.dismiss(animated: true)
        cleanupVideoPlayer()
        // Optionally show an error to the user
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        print("Modal WebView failed provisional navigation: \(error.localizedDescription)")
        webView.parentViewController?.dismiss(animated: true)
        cleanupVideoPlayer()
    }
}

// Helper to find parent VC for WKWebView dismissal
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


// Helper Extension to clean HTML string (basic example)
extension String {
    func convertHTMLToString() -> String? {
        guard let data = self.data(using: .utf8) else { return nil }
        do {
            // Options to interpret as HTML and use document attributes for encoding
            let attributedString = try NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil)
            return attributedString.string // Return plain string
        } catch {
            print("Error converting HTML to String: \(error)")
            return nil // Return nil on error
        }
    }
}
