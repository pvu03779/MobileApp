import UIKit
import PhotosUI
import Combine

class CongratulationsViewController: UIViewController, PHPickerViewControllerDelegate {

    // MARK: - Properties
    var recipeId: Int!
    var recipeTitle: String!

    private let profileManager = ProfileManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var selectedImageData: Data?

    // MARK: - Outlets
    @IBOutlet weak var photoImageView: UIImageView!
    @IBOutlet weak var pickPhotoButton: UIButton! // Connect this to the NEW camera button
    @IBOutlet weak var saveFavoriteButton: UIButton!
    @IBOutlet weak var saveCreationButton: UIButton!
    @IBOutlet weak var finishButton: UIButton!
    // @IBOutlet weak var feedbackLabel: UILabel! // Remove this outlet

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        self.navigationItem.hidesBackButton = true
        self.title = "Congratulations!"

        setupInitialUI()
        setupBindings()
    }

    // MARK: - Setup
    private func setupInitialUI() {
        // photoImageView styling (corner radius set in storyboard)
        photoImageView.contentMode = .scaleAspectFill
        photoImageView.clipsToBounds = true
        photoImageView.backgroundColor = .secondarySystemBackground // Placeholder bg
        saveCreationButton.isHidden = true
        updateUIStates()

    }

    private func setupBindings() {
        profileManager.$savedRecipes
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateUIStates()
            }
            .store(in: &cancellables)
    }

    // MARK: - UI State Management
    private func updateUIStates() {
        let isAlreadySaved = profileManager.isRecipeSaved(id: recipeId)

        // Configure Save Favorite Button (Using configuration API for consistency)
        var favConfig = saveFavoriteButton.configuration ?? UIButton.Configuration.filled() // Use filled to match storyboard
        favConfig.image = UIImage(systemName: isAlreadySaved ? "heart.fill" : "heart")
        favConfig.imagePadding = 5
        favConfig.title = isAlreadySaved ? "Saved Recipe" : "Save Recipe" // Updated text
        // Style set in storyboard (black background, capsule)
        saveFavoriteButton.configuration = favConfig
        saveFavoriteButton.isEnabled = !isAlreadySaved
        saveFavoriteButton.alpha = saveFavoriteButton.isEnabled ? 1.0 : 0.5 // Dim if disabled

        // Configure Save Creation Button
        var createConfig = saveCreationButton.configuration ?? UIButton.Configuration.filled()
        createConfig.title = "Save to Creations"
         // Style set in storyboard (black background, capsule)
        saveCreationButton.configuration = createConfig
        saveCreationButton.isEnabled = (selectedImageData != nil) // Enable only if photo selected
        saveCreationButton.alpha = saveCreationButton.isEnabled ? 1.0 : 0.5 // Dim if disabled

        // Configure Finish Button (Style mostly set in storyboard)
        var finishConfig = finishButton.configuration ?? UIButton.Configuration.filled()
        finishConfig.title = "Finish"
         // Style set in storyboard (light gray, capsule)
        finishButton.configuration = finishConfig
        
        // Configure Camera Button (Style set in storyboard)
         var cameraConfig = pickPhotoButton.configuration ?? UIButton.Configuration.filled()
         // Keep image set in storyboard
         pickPhotoButton.configuration = cameraConfig
         
         // If a creation was just successfully saved, maybe disable Save Creation button again?
         // Check a flag or state if needed.
    }

    // MARK: - Actions
    @IBAction func pickPhotoButtonTapped(_ sender: UIButton) {
        var config = PHPickerConfiguration()
        config.selectionLimit = 1
        config.filter = .images

        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    @IBAction func saveFavoriteButtonTapped(_ sender: UIButton) {
        Task {
            do {
                try await profileManager.saveFavoriteRecipe(id: recipeId)
                // UI updates automatically via binding
                 showFeedback(message: "Recipe saved to favorites!", isError: false) // Optional feedback
            } catch {
                showFeedback(message: "Error saving favorite: \(error.localizedDescription)", isError: true)
            }
        }
    }

    @IBAction func saveCreationButtonTapped(_ sender: UIButton) {
        guard let imageData = selectedImageData else {
             showFeedback(message: "Please select a photo first.", isError: true) // Feedback if no image
            return
        }

        Task {
            do {
                try await profileManager.saveCreation(recipeId: recipeId, recipeTitle: recipeTitle, imageData: imageData)
                showFeedback(message: "Creation saved successfully!", isError: false)
                // Disable button after saving (UI binding might handle this depending on logic)
                 sender.isEnabled = false
                 sender.alpha = 0.5
            } catch {
                showFeedback(message: "Error saving creation: \(error.localizedDescription)", isError: true)
            }
        }
    }

    @IBAction func finishButtonTapped(_ sender: UIButton) {
        // Pop back to the root of the navigation stack (the main tab bar)
        self.navigationController?.popToRootViewController(animated: true)
    }

    // MARK: - PHPickerViewControllerDelegate
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)

        guard let provider = results.first?.itemProvider else { return }

        if provider.canLoadObject(ofClass: UIImage.self) {
            provider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
                guard let self = self, let image = object as? UIImage else { return }

                // Compress image data
                self.selectedImageData = image.jpegData(compressionQuality: 0.8) // Use compression

                DispatchQueue.main.async {
                    self.photoImageView.image = image
                    self.updateUIStates() // Re-enable save creation button
                }
            }
        }
    }

    // MARK: - Helpers (Using simple alert for feedback now)
    private func showFeedback(message: String, isError: Bool) {
        let alert = UIAlertController(title: isError ? "Error" : "Success", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
        
        // Alternative: Use a temporary label if you prefer that style
        // feedbackLabel?.text = message
        // feedbackLabel?.textColor = isError ? .systemRed : .systemGreen
        // feedbackLabel?.isHidden = false
        // // Hide label after a delay
        // DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
        //     self?.feedbackLabel?.isHidden = true
        // }
    }
}
