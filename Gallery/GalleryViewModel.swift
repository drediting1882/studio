//
//  GalleryViewModel.swift
//  Gallery
//
//  Created by AV on 10/05/20.
//

import Foundation
import CoreData
import PhotosUI
import UIKit
import AVFoundation

class GalleryViewModel {
    
    var mediaItems: [Media] = []

    var reloadCollectionView: (() -> Void)?
    var updateLoadingStatus: ((Bool) -> Void)?
    
    func fetchMediaItems() {
        mediaItems = CoreDataManager.shared.fetchMediaItems()
        print(mediaItems)
        reloadCollectionView?()
    }
    
    func numberOfItems() -> Int {
        return mediaItems.count
    }
    
    func item(at index: Int) -> Media {
        return mediaItems[index]
    }
    
    func processPickerResults(results: [PHPickerResult]) {
        guard !results.isEmpty else { return }
        
        updateLoadingStatus?(true)
        
        let dispatchGroup = DispatchGroup()
        
        for result in results {
            dispatchGroup.enter()
            let itemProvider = result.itemProvider
            
            if itemProvider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) {
                loadFile(itemProvider: itemProvider, typeIdentifier: UTType.movie.identifier, isVideo: true) {
                    dispatchGroup.leave()
                }
            } else if itemProvider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                loadFile(itemProvider: itemProvider, typeIdentifier: UTType.image.identifier, isVideo: false) {
                    dispatchGroup.leave()
                }
            } else {
                dispatchGroup.leave()
            }
        }
        
        dispatchGroup.notify(queue: .main) {
            self.updateLoadingStatus?(false)
            self.fetchMediaItems()
        }
    }
    
    private func loadFile(itemProvider: NSItemProvider, typeIdentifier: String, isVideo: Bool, completion: @escaping () -> Void) {
        itemProvider.loadFileRepresentation(forTypeIdentifier: typeIdentifier) { url, error in
            guard let url = url, error == nil else {
                completion()
                return
            }
            
            // Copy file to Documents directory
            let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let fileName = "\(Int(Date().timeIntervalSince1970 * 1000))" + (isVideo ? ".mov" : ".jpg")
            let destinationURL = documentsDirectory.appendingPathComponent(fileName)
            
            do {
                try FileManager.default.copyItem(at: url, to: destinationURL)
                CoreDataManager.shared.saveMediaItem(filePath: fileName, fileName: fileName, type: isVideo ? "video" : "image") { success in
                    if !success {
                        print("Failed to save to CoreData")
                    }
                }
            } catch {
                print("Error saving file: \(error)")
            }
            
            completion()
        }
    }
    
    func generateThumbnail(url: URL, completion: @escaping (UIImage?) -> Void) {
        DispatchQueue.global().async {
            let asset = AVAsset(url: url)
            let assetImgGenerate = AVAssetImageGenerator(asset: asset)
            assetImgGenerate.appliesPreferredTrackTransform = true
            let time = CMTimeMake(value: 1, timescale: 2)
            do {
                let img = try assetImgGenerate.copyCGImage(at: time, actualTime: nil)
                let thumbnail = UIImage(cgImage: img)
                completion(thumbnail)
            } catch {
                print("Error generating thumbnail: \(error.localizedDescription)")
                completion(nil)
            }
        }
    }
    
    
    func deleteItem(at index: Int) {

        let itemToDelete = mediaItems[index]
        guard !itemToDelete.id.isEmpty else { return }
        
        CoreDataManager.shared.deleteMediaItem(id: itemToDelete.id) { [weak self] success in
            if success {
                DispatchQueue.main.async {
                    if !itemToDelete.filePath.isEmpty {
                        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                        let fileURL = documentsDirectory.appendingPathComponent(itemToDelete.filePath)
                        try? FileManager.default.removeItem(at: fileURL)
                    }
                    
                    self?.mediaItems.remove(at: index)
                    self?.reloadCollectionView?()
                }
            }
        }
    }
    
    func downloadItem(at index: Int) {
        let itemToDownload = mediaItems[index]
        guard !itemToDownload.filePath.isEmpty else { return }
        
        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let fileURL = documentsDirectory.appendingPathComponent(itemToDownload.filePath)
        
        if itemToDownload.mediaType == "video" {
            if UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(fileURL.path) {
                UISaveVideoAtPathToSavedPhotosAlbum(fileURL.path, nil, nil, nil)
            }
        } else {
            if let image = UIImage(contentsOfFile: fileURL.path) {
                UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            }
        }
    }
}


