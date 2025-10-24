import UIKit

extension UIImageView {
    @discardableResult
    func loadImage(fromURL urlString: String) -> URLSessionDataTask? {
        guard let url = URL(string: urlString) else {
            print("Error: \(urlString)")
            self.image = UIImage(systemName: "photo")
            return nil
        }

        let task = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            if let error = error {
                print("Error\(url): \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.image = UIImage(systemName: "exclamationmark.triangle")
                }
                return
            }

            guard let data = data, let downloadedImage = UIImage(data: data) else {
                print("Error: \(url)")
                DispatchQueue.main.async {
                    self?.image = UIImage(systemName: "photo")                }
                return
            }

            DispatchQueue.main.async {
                    self?.image = downloadedImage
            }
        }
        
        task.resume()
        return task
    }
}
