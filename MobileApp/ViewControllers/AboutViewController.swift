//
//  AboutViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 14/10/2025.
//

import Foundation

import UIKit

class AboutViewController: UIViewController {

    @IBOutlet weak var contentView: UIView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.title = "About"
        
        
        populateContentView()
    }
    
    private func populateContentView() {
     
        let appInfoView = createAttributionRow(
            title: "Kitchen Co-Pilot",
            detail: "Designed by Bach Viet Pham (ID: 33278385).",
            titleFont: .preferredFont(forTextStyle: .largeTitle, weight: .bold),
            detailFont: .preferredFont(forTextStyle: .subheadline)
        )
        let divider1 = createDivider()

        let designHeader = createSectionHeader(title: "Design")
        let designBody = createSectionBody(attributions: [
            ("UI/UX", "Guided by Apple's Human Interface Guidelines."),
            ("Typography", "The app uses the \"Poppins\" font."),
            ("Color Palette", "Features Soft Sage Green, Papaya Orange, and Dark Slate Grey.")
        ])
        let divider2 = createDivider()
        
        let backendHeader = createSectionHeader(title: "Backend & Cloud Services")
        let backendBody = createSectionBody(attributions: [
            ("Firebase", "Powered by the Firebase Cloud Platform for authentication and database services."),
            ("• Firebase Auth", "Handles user sign-up and login."),
            ("• Cloud Firestore", "Real-time, NoSQL database for shopping lists and user profiles.")
        ])
        let divider3 = createDivider()
        
        let apiHeader = createSectionHeader(title: "Third-Party APIs")
        let apiBody = createSectionBody(attributions: [
            ("Spoonacular API", "Recipe and food data is sourced from the Spoonacular API.")
        ])
        let divider4 = createDivider()

        let frameworksHeader = createSectionHeader(title: "Apple Frameworks & Technologies")
        let frameworksBody = createSectionBody(attributions: [
            ("UIKit & Storyboards", "The user interface is built with a hybrid Storyboard and programmatic UIKit approach."),
            ("Swift Concurrency", "Uses modern async/await for network requests and data handling."),
            ("URLSession", "Manages networking to communicate with the Spoonacular API."),
            ("Combine", "Used for reactive data binding between ViewModels and ViewControllers.")
        ])

        // --- Add all views to an array for easy setup ---
        let allViews = [
            appInfoView, divider1,
            designHeader, designBody, divider2,
            backendHeader, backendBody, divider3,
            apiHeader, apiBody, divider4,
            frameworksHeader, frameworksBody
        ]
        
    
        for aView in allViews {
            aView.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(aView)
        }
        
        // --- Create the vertical chain of constraints ---
        NSLayoutConstraint.activate([

            appInfoView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            
       
            divider1.topAnchor.constraint(equalTo: appInfoView.bottomAnchor, constant: 24),
            designHeader.topAnchor.constraint(equalTo: divider1.bottomAnchor, constant: 24),
            designBody.topAnchor.constraint(equalTo: designHeader.bottomAnchor, constant: 8),
            divider2.topAnchor.constraint(equalTo: designBody.bottomAnchor, constant: 24),
            backendHeader.topAnchor.constraint(equalTo: divider2.bottomAnchor, constant: 24),
            backendBody.topAnchor.constraint(equalTo: backendHeader.bottomAnchor, constant: 8),
            divider3.topAnchor.constraint(equalTo: backendBody.bottomAnchor, constant: 24),
            apiHeader.topAnchor.constraint(equalTo: divider3.bottomAnchor, constant: 24),
            apiBody.topAnchor.constraint(equalTo: apiHeader.bottomAnchor, constant: 8),
            divider4.topAnchor.constraint(equalTo: apiBody.bottomAnchor, constant: 24),
            frameworksHeader.topAnchor.constraint(equalTo: divider4.bottomAnchor, constant: 24),
            frameworksBody.topAnchor.constraint(equalTo: frameworksHeader.bottomAnchor, constant: 8),

  
            frameworksBody.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20)
        ])
        

        for aView in allViews {
            NSLayoutConstraint.activate([
                aView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
                aView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)
            ])
        }
    }
}


// MARK: - UI Creation Helper Functions
private extension AboutViewController {
    
    func createSectionHeader(title: String) -> UILabel {
        let label = UILabel()
        label.text = title
        label.font = UIFont.preferredFont(forTextStyle: .title2, weight: .semibold)
        return label
    }
    
    func createAttributionRow(title: String, detail: String, titleFont: UIFont = .preferredFont(forTextStyle: .headline), detailFont: UIFont = .preferredFont(forTextStyle: .subheadline)) -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = titleFont
        titleLabel.numberOfLines = 0
        
        let detailLabel = UILabel()
        detailLabel.text = detail
        detailLabel.font = detailFont
        detailLabel.textColor = .secondaryLabel
        detailLabel.numberOfLines = 0
        
        let stackView = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
        stackView.axis = .vertical
        stackView.spacing = 4
        
        return stackView
    }
    
    func createSectionBody(attributions: [(String, String)]) -> UIView {
        let rows = attributions.map { createAttributionRow(title: $0.0, detail: $0.1) }
        let stackView = UIStackView(arrangedSubviews: rows)
        stackView.axis = .vertical
        stackView.spacing = 16
        return stackView
    }
    
    func createDivider() -> UIView {
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return divider
    }
}

// Helper for creating fonts with a specific weight
extension UIFont {
    static func preferredFont(forTextStyle style: TextStyle, weight: Weight) -> UIFont {
        let metrics = UIFontMetrics(forTextStyle: style)
        let desc = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
        let font = UIFont.systemFont(ofSize: desc.pointSize, weight: weight)
        return metrics.scaledFont(for: font)
    }
}
