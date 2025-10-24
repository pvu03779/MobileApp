//
//  CreationsViewController.swift
//  MobileApp
//
//  Created by Bach Viet on 16/10/2025.
//

import UIKit

class CreationsViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    @IBOutlet weak var collectionView: UICollectionView!
    
    private var creations: [Creation] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.dataSource = self
        collectionView.delegate = self
    }
    

    func update(with creations: [Creation]) {
        self.creations = creations
        collectionView.reloadData()
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return creations.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "ProfileGridCreationCell", for: indexPath) as! ProfileGridCreationCell
        let creation = creations[indexPath.item]
        cell.configure(with: creation)
        return cell
    }
    

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {

        let width = collectionView.bounds.width / 3

        return CGSize(width: width, height: width)
    }


    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        return 0
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 0
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAt section: Int) -> UIEdgeInsets {
        return UIEdgeInsets.zero
    }
}

class ProfileGridCreationCell: UICollectionViewCell {
    @IBOutlet weak var imageView: UIImageView!

    private var imageLoadingTask: URLSessionDataTask?

    override func prepareForReuse() {
        super.prepareForReuse()
        imageLoadingTask?.cancel()
        imageView.image = nil
    }

    func configure(with creation: Creation) {
        self.imageView.image = FileManagerHelper.shared.loadImage(fileName: creation.imageUrl)
    }

    func configure(with recipe: RecipeDetail) {
        if let imageUrl = recipe.image {
            imageLoadingTask = imageView.loadImage(fromURL: imageUrl)
        }
    }
}
