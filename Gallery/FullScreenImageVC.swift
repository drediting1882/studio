//
//  FullScreenImageVC.swift
//  Gallery
//
//  Created by AV on 10/05/20.
//

import UIKit
import AVFoundation

class FullScreenImageVC: UIViewController {
    
    var viewModel: FullScreenImageViewModel!
    var collectionView: UICollectionView!
    var indexLabel: UILabel!
    var didMoveTo: ((Int) -> Void)?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupCollectionView()
        setupIndexLabel()
        scrollToInitialIndex()
    }
    
    func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        layout.itemSize = view.bounds.size
        
        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.backgroundColor = .black
        collectionView.isPagingEnabled = true
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(FullScreenImageCell.self, forCellWithReuseIdentifier: "FullScreenImageCell")
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(collectionView)
    }
    
    func setupIndexLabel() {
        indexLabel = UILabel()
        indexLabel.translatesAutoresizingMaskIntoConstraints = false
        indexLabel.textColor = .white
        indexLabel.font = UIFont.boldSystemFont(ofSize: 18)
        indexLabel.textAlignment = .center
        indexLabel.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        indexLabel.layer.cornerRadius = 10
        indexLabel.clipsToBounds = true
        view.addSubview(indexLabel)
        
        NSLayoutConstraint.activate([
            indexLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            indexLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            indexLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
            indexLabel.heightAnchor.constraint(equalToConstant: 30)
        ])
        
        updateIndexLabel(index: viewModel.initialIndex)
    }
    
    func updateIndexLabel(index: Int) {
        let total = viewModel.numberOfItems()
        indexLabel.text = "\(index + 1)/\(total)"
    }
    
    func scrollToInitialIndex() {
        DispatchQueue.main.async {
            let indexPath = IndexPath(item: self.viewModel.initialIndex, section: 0)
            self.collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
        }
    }
}

extension FullScreenImageVC: UICollectionViewDelegate, UICollectionViewDataSource {
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        let index = Int(scrollView.contentOffset.x / scrollView.frame.width)
        updateIndexLabel(index: index)
        didMoveTo?(index)
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.numberOfItems()
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "FullScreenImageCell", for: indexPath) as? FullScreenImageCell else {
            return UICollectionViewCell()
        }
        
        let mediaItem = viewModel.item(at: indexPath.item)
        let filePath = mediaItem.filePath
        if !filePath.isEmpty {
            let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let fileURL = documentsDirectory.appendingPathComponent(filePath)
            
            if mediaItem.mediaType == "video" {
                // For video, we might want to show a thumbnail or a play button.
                // For now, let's just show the thumbnail if available or a placeholder.
                // Reusing the logic from GalleryVC would be ideal, but for simplicity:
                 let asset = AVAsset(url: fileURL)
                 let assetImgGenerate = AVAssetImageGenerator(asset: asset)
                 assetImgGenerate.appliesPreferredTrackTransform = true
                 let time = CMTimeMake(value: 1, timescale: 2)
                 do {
                     let img = try assetImgGenerate.copyCGImage(at: time, actualTime: nil)
                     let thumbnail = UIImage(cgImage: img)
                     cell.configure(with: thumbnail)
                 } catch {
                     cell.configure(with: nil)
                 }
            } else {
                let image = UIImage(contentsOfFile: fileURL.path)
                cell.configure(with: image)
            }
        }
        
        return cell
    }
}
