//
//  InteractiveCookingViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 16/10/2025.
//

import UIKit

class InteractiveCookingViewController: UIViewController {

    // MARK: - Properties
    var steps: [Step] = []
    var recipe: RecipeDetail!

    private var currentIndex = 0

    // MARK: - Outlets
    @IBOutlet weak var recipeImageView: UIImageView!
    @IBOutlet weak var stepLabel: UILabel!
    @IBOutlet weak var timerProgressView: UIProgressView!
    @IBOutlet weak var timerLabel: UILabel! // Outlet for the time display label
    @IBOutlet weak var previousButton: UIButton!
    @IBOutlet weak var nextButton: UIButton!

    // Removed timerStackView, timerIconImageView outlets

    // Timer Properties
    private var countdownTimer: Timer?
    private var totalSecondsForStep: Int = 0
    private var remainingSeconds: Int = 0 {
        // Update timer label whenever remainingSeconds changes
        didSet {
            timerLabel.text = formatTime(seconds: remainingSeconds)
        }
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = "Cooking"
        configureImageView()
        configureButtons()
        displayStep(at: currentIndex)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopTimer()
    }

    // MARK: - Setup Helpers
    private func configureImageView() {
        recipeImageView.contentMode = .scaleAspectFill
        recipeImageView.clipsToBounds = true
    }

    private func configureButtons() {
        var prevConfig = UIButton.Configuration.filled()
        prevConfig.title = "← Previous"
        prevConfig.baseBackgroundColor = .systemGray
        prevConfig.baseForegroundColor = .white
        prevConfig.cornerStyle = .medium
        prevConfig.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        prevConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
            return outgoing
        }
        previousButton.configuration = prevConfig

        var nextConfig = UIButton.Configuration.filled()
        nextConfig.title = "Next →"
        nextConfig.baseBackgroundColor = .systemOrange
        nextConfig.baseForegroundColor = .white
        nextConfig.cornerStyle = .medium
        nextConfig.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        nextConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
            return outgoing
        }
        nextButton.configuration = nextConfig
    }


    // MARK: - Step Display Logic
    private func displayStep(at index: Int) {
        guard index >= 0 && index < steps.count else { return }

        currentIndex = index
        let currentStep = steps[index]

        stepLabel.text = "\(currentStep.number). \(currentStep.step)"
        recipeImageView.loadImage(fromURL: recipe.image ?? "")

        updateButtonStates()
        setupTimerIfNeeded(for: currentStep)
    }

    private func updateButtonStates() {
        previousButton.isEnabled = currentIndex > 0
        previousButton.alpha = previousButton.isEnabled ? 1.0 : 0.5

        var nextConfig = nextButton.configuration
        if currentIndex == steps.count - 1 {
            nextConfig?.title = "Finish Recipe →"
        } else {
            nextConfig?.title = "Next →"
            nextConfig?.baseBackgroundColor = .systemOrange
        }
        nextButton.configuration = nextConfig
    }

    // MARK: - Timer Logic with Progress View and Label
    private func setupTimerIfNeeded(for step: Step) {
        stopTimer()

        guard let durationMinutes = step.lengthInMinutes, durationMinutes > 0 else {
            print("No timer needed for step \(step.number)")
            timerProgressView.isHidden = true
            timerLabel.isHidden = true // Hide label too
            return
        }

        print("Setting up timer for step \(step.number) with duration: \(durationMinutes) minutes")

        totalSecondsForStep = durationMinutes * 60
        remainingSeconds = totalSecondsForStep // didSet updates the label here

        timerProgressView.progress = 1.0
        timerProgressView.isHidden = false
        timerLabel.isHidden = false // Show label

        countdownTimer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(timerTick), userInfo: nil, repeats: true)
    }

    @objc private func timerTick() {
        remainingSeconds -= 1 // didSet updates the label
        print("Timer tick: \(remainingSeconds) seconds remaining for step \(currentIndex + 1)")

        let progress = max(0.0, Float(remainingSeconds) / Float(totalSecondsForStep))

        UIView.animate(withDuration: 0.5) {
              self.timerProgressView.setProgress(progress, animated: true)
        }

        if remainingSeconds <= 0 {
            stopTimer()
            print("Timer finished for step \(currentIndex + 1)")
            timerProgressView.progress = 0.0
            // Keep label showing "00:00"
        }
    }

    private func stopTimer() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        print("Timer invalidated/stopped for step \(currentIndex + 1)")
    }

    // MARK: - Formatting Helper (Restored for Label)
    private func formatTime(seconds: Int) -> String {
        let minutes = max(0, (seconds % 3600) / 60)
        let secs = max(0, (seconds % 3600) % 60)
        return String(format: "%02d:%02d", minutes, secs)
    }

    // MARK: - Actions
    @IBAction func previousButtonTapped(_ sender: UIButton) {
        displayStep(at: currentIndex - 1)
    }

    @IBAction func nextButtonTapped(_ sender: UIButton) {
        if currentIndex < steps.count - 1 {
            displayStep(at: currentIndex + 1)
        } else {
            navigateToCongratulations()
        }
    }

    // MARK: - Navigation
    private func navigateToCongratulations() {
         guard let congratsVC = storyboard?.instantiateViewController(withIdentifier: "CongratulationsViewController") as? CongratulationsViewController else {
              return
          }
          congratsVC.recipeId = self.recipe.id
          congratsVC.recipeTitle = self.recipe.title
          navigationController?.pushViewController(congratsVC, animated: true)
    }
}
