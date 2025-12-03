//
//  Media.swift
//  Gallery
//
//  Created by AV on 10/05/20.
//

import Foundation
import ObjectMapper
import CoreData

class Media: Mappable {

    var id: String = ""
    var filePath: String = ""
    var mediaType: String = ""
    var creationDate: Date?

    // Required initializer for Mappable
    required init?(map: Map) {}
    
    // Convenience init for CoreData
    init(managedObject: NSManagedObject) {
        if let uuid = managedObject.value(forKey: "id") as? UUID {
            self.id = uuid.uuidString
        }
        self.filePath = managedObject.value(forKey: "filePath") as? String ?? ""
        self.mediaType = managedObject.value(forKey: "mediaType") as? String ?? ""
        self.creationDate = managedObject.value(forKey: "createDate") as? Date
    }

    // Main mapping function
    func mapping(map: Map) {
        id            <- map["id"]
        filePath      <- map["filePath"]
        mediaType     <- map["mediaType"]
        creationDate  <- (map["creationDate"], DateTransform())
    }
}
