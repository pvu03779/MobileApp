import UIKit

extension UIImageView {
    // This function downloads an image from a URL string and sets it on the UIImageView.
    // It returns the URLSessionDataTask so the caller can cancel it if needed (e.g., in prepareForReuse).
    @discardableResult // Add this if you don't always need to use the returned task
    func loadImage(fromURL urlString: String) -> URLSessionDataTask? {
        // Ensure the URL string is valid
        guard let url = URL(string: urlString) else {
            print("Error: Invalid URL string: \(urlString)")
            // Set a placeholder or clear the image on error
            self.image = UIImage(systemName: "photo") // Or nil
            return nil
        }

        // Use a weak self capture to avoid retain cycles
        let task = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            // Check for errors and ensure data exists
            if let error = error {
                print("Error loading image from \(url): \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.image = UIImage(systemName: "exclamationmark.triangle") // Error placeholder
                }
                return
            }

            guard let data = data, let downloadedImage = UIImage(data: data) else {
                print("Error: No data or image could not be created from data for URL: \(url)")
                DispatchQueue.main.async {
                    self?.image = UIImage(systemName: "photo") // Placeholder
                }
                return
            }

            // Update the UI on the main thread
            DispatchQueue.main.async {
                // Ensure the cell hasn't been reused for a different image while downloading
                // (Optional but good practice if you handle cancellation elsewhere)
                // if self?.imageURL == url { // You'd need to add an imageURL property to track this
                    self?.image = downloadedImage
                // }
            }
        }
        
        task.resume()
        return task
    }
}
