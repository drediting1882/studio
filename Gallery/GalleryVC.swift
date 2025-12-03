//
//  ViewController.swift
//  Gallery
//
//  Created by AV on 10/05/20.
//

import UIKit
import PhotosUI
import NVActivityIndicatorView
import CoreData
import UniformTypeIdentifiers
import AVFoundation

class GalleryVC: UIViewController {
    
    var viewModel = GalleryViewModel()
    var loader: NVActivityIndicatorView!
    
    @IBOutlet weak var galleryCollView: UICollectionView!
    
    @IBOutlet weak var pickerBtn: UIButton!
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupLoader()
        self.loader.startAnimating()
        setupViewModel()
        viewModel.fetchMediaItems()
    }
    
    func setupViewModel() {
        viewModel.reloadCollectionView = { [weak self] in
            DispatchQueue.main.async {
                self?.galleryCollView.delegate = self
                self?.galleryCollView.dataSource = self
                self?.galleryCollView.reloadData()
                self?.loader.stopAnimating()

            }
        }
        
        viewModel.updateLoadingStatus = { [weak self] isLoading in
            DispatchQueue.main.async {
                if isLoading {
                    self?.loader.startAnimating()
                } else {
                    self?.loader.stopAnimating()
                }
            }
        }
    }
    
    func setupLoader() {
        let frame = CGRect(x: 0, y: 0, width: 50, height: 50)
        loader = NVActivityIndicatorView(frame: frame, type: .ballSpinFadeLoader, color: .gray, padding: 0)
        loader.center = view.center
        view.addSubview(loader)
    }
    

    
    
    
    @IBAction func pickerBtn_Click(_ sender: Any) {
        checkPermission()
    }
    
    func checkPermission() {
        let status = PHPhotoLibrary.authorizationStatus()
        switch status {
        case .authorized, .limited:
            openPicker()
        case .denied, .restricted:
            showSettingsAlert()
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization { status in
                DispatchQueue.main.async {
                    if status == .authorized || status == .limited {
                        self.openPicker()
                    }
                }
            }
        @unknown default:
            break
        }
    }
    
    func openPicker() {
        var config = PHPickerConfiguration()
        config.selectionLimit = 0 // 0 means no limit
        config.filter = .any(of: [.images, .videos])
        
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }
    
    func showSettingsAlert() {
        let alert = UIAlertController(title: "Permission Denied", message: "Please allow access to your photos in Settings.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Settings", style: .default, handler: { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    
    
}

extension GalleryVC: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        print("result" , results)
        viewModel.processPickerResults(results: results)
    }
}

extension GalleryVC: UICollectionViewDelegate , UICollectionViewDataSource ,  UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.numberOfItems()
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "galleryCollViewCell", for: indexPath) as? galleryCollViewCell else { return UICollectionViewCell() }
        
        let mediaItem = viewModel.item(at: indexPath.row)
        let filePath = mediaItem.filePath
        if !filePath.isEmpty {
            let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let fileURL = documentsDirectory.appendingPathComponent(filePath)
            
            if mediaItem.mediaType == "video" {
                cell.videoPlayImg.isHidden = false
                viewModel.generateThumbnail(url: fileURL) { image in
                    DispatchQueue.main.async {
                        if let updateCell = collectionView.cellForItem(at: indexPath) as? galleryCollViewCell {
                            updateCell.mainImgView.image = image
                        }
                    }
                }
            } else {
                cell.videoPlayImg.isHidden = true
                cell.mainImgView.image = UIImage(contentsOfFile: fileURL.path)
            }
            
            cell.deleteBtn.tag = indexPath.row
            cell.deleteBtn.addTarget(self, action: #selector(deleteBtnClick(_:)), for: .touchUpInside)
            
            cell.downloadBtn.tag = indexPath.row
            cell.downloadBtn.addTarget(self, action: #selector(downloadBtnClick(_:)), for: .touchUpInside)
        }
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let fullScreenViewModel = FullScreenImageViewModel(mediaItems: viewModel.mediaItems, initialIndex: indexPath.item)
        let fullScreenVC = FullScreenImageVC()
        fullScreenVC.viewModel = fullScreenViewModel
        fullScreenVC.didMoveTo = { [weak self] index in
            let indexPath = IndexPath(item: index, section: 0)
            self?.galleryCollView.scrollToItem(at: indexPath, at: .centeredVertically, animated: false)
        }
        navigationController?.pushViewController(fullScreenVC, animated: true)
    }
    
    @objc func deleteBtnClick(_ sender: UIButton) {
        let alert = UIAlertController(title: "Delete", message: "Are you sure you want to delete this item?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { _ in
            self.viewModel.updateLoadingStatus?(true)
            self.viewModel.deleteItem(at: sender.tag)
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    
    @objc func downloadBtnClick(_ sender: UIButton) {
        let alert = UIAlertController(title: "Download", message: "Do you want to download this item to Photos?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Download", style: .default, handler: { _ in
            self.viewModel.downloadItem(at: sender.tag)
            
            let successAlert = UIAlertController(title: "Saved", message: "Media saved to Photos", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(successAlert, animated: true)
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    

    
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        
//        let columns: CGFloat = 4
//        let spacing: CGFloat = 4
//        let totalSpacing = (columns - 1) * spacing
//        let side = floor((collectionView.bounds.width - totalSpacing) / columns)
        
        let width = (collectionView.bounds.width - 41) / CGFloat(isPhone ? 3 : 5)
        return CGSize(width: width, height: width)
        
    }
    
}



class galleryCollViewCell: UICollectionViewCell {
    
    @IBOutlet weak var mainBgView: UIView!
    @IBOutlet weak var mainImgView: UIImageView!
    @IBOutlet weak var videoPlayImg: UIImageView!
    @IBOutlet weak var deleteBtn: UIButton!
    @IBOutlet weak var downloadBtn: UIButton!
    
}
