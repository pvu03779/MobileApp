import UIKit
import PhotosUI
import Combine

class CongratulationsViewController: UIViewController, PHPickerViewControllerDelegate {
    var recipeId: Int!
    var recipeTitle: String!

    private let profileManager = ProfileManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var selectedImageData: Data?

    @IBOutlet weak var photoImageView: UIImageView!
    @IBOutlet weak var pickPhotoButton: UIButton!
    @IBOutlet weak var saveFavoriteButton: UIButton!
    @IBOutlet weak var saveCreationButton: UIButton!
    @IBOutlet weak var finishButton: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        self.navigationItem.hidesBackButton = true
        self.title = "Congratulations!"

        setupInitialUI()
        setupBindings()
    }

    private func setupInitialUI() {
        photoImageView.contentMode = .scaleAspectFill
        photoImageView.clipsToBounds = true
        photoImageView.backgroundColor = .secondarySystemBackground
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

    private func updateUIStates() {
        let isAlreadySaved = profileManager.isRecipeSaved(id: recipeId)

        var favConfig = saveFavoriteButton.configuration ?? UIButton.Configuration.filled()
        favConfig.image = UIImage(systemName: isAlreadySaved ? "heart.fill" : "heart")
        favConfig.imagePadding = 5
        favConfig.title = isAlreadySaved ? "Saved Recipe" : "Save Recipe"
        saveFavoriteButton.configuration = favConfig
        saveFavoriteButton.isEnabled = !isAlreadySaved
        saveFavoriteButton.alpha = saveFavoriteButton.isEnabled ? 1.0 : 0.5

        var createConfig = saveCreationButton.configuration ?? UIButton.Configuration.filled()
        createConfig.title = "Save to Creations"
        saveCreationButton.configuration = createConfig
        saveCreationButton.isEnabled = (selectedImageData != nil)
        saveCreationButton.alpha = saveCreationButton.isEnabled ? 1.0 : 0.5

        var finishConfig = finishButton.configuration ?? UIButton.Configuration.filled()
        finishConfig.title = "Finish"
        finishButton.configuration = finishConfig
        
         var cameraConfig = pickPhotoButton.configuration ?? UIButton.Configuration.filled()
         pickPhotoButton.configuration = cameraConfig
    }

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
                 showFeedback(message: "Recipe saved to favorites!", isError: false)
            } catch {
                showFeedback(message: "Error saving favorite: \(error.localizedDescription)", isError: true)
            }
        }
    }

    @IBAction func saveCreationButtonTapped(_ sender: UIButton) {
        guard let imageData = selectedImageData else {
             showFeedback(message: "Please select a photo first.", isError: true)
            return
        }

        Task {
            do {
                try await profileManager.saveCreation(recipeId: recipeId, recipeTitle: recipeTitle, imageData: imageData)
                showFeedback(message: "Creation saved successfully!", isError: false)
                 sender.isEnabled = false
                 sender.alpha = 0.5
            } catch {
                showFeedback(message: "Error saving creation: \(error.localizedDescription)", isError: true)
            }
        }
    }

    @IBAction func finishButtonTapped(_ sender: UIButton) {
        self.navigationController?.popToRootViewController(animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)

        guard let provider = results.first?.itemProvider else { return }

        if provider.canLoadObject(ofClass: UIImage.self) {
            provider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
                guard let self = self, let image = object as? UIImage else { return }

                self.selectedImageData = image.jpegData(compressionQuality: 0.8)

                DispatchQueue.main.async {
                    self.photoImageView.image = image
                    self.updateUIStates()
                }
            }
        }
    }

    private func showFeedback(message: String, isError: Bool) {
        let alert = UIAlertController(title: isError ? "Error" : "Success", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
