//
//  FullScreenImageViewModel.swift
//  Gallery
//
//  Created by AV on 10/05/20.
//

import Foundation
import UIKit

class FullScreenImageViewModel {
    
    private var mediaItems: [Media]
    var initialIndex: Int
    
    init(mediaItems: [Media], initialIndex: Int) {
        self.mediaItems = mediaItems
        self.initialIndex = initialIndex
    }
    
    func numberOfItems() -> Int {
        return mediaItems.count
    }
    
    func item(at index: Int) -> Media {
        return mediaItems[index]
    }
}
