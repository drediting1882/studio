//
//  CoreDataManager.swift
//  Gallery
//
//  Created by AV on 10/05/20.
//

import UIKit
import CoreData

class CoreDataManager {
    
    static let shared = CoreDataManager()
    
    private init() {}
    
    func saveMediaItem(filePath: String, fileName: String, type: String, completion: @escaping (Bool) -> Void) {
        
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            completion(false)
            return
        }
        
        let managedContext = appDelegate.persistentContainer.viewContext
        let entity = NSEntityDescription.entity(forEntityName: "MediaItem", in: managedContext)!
        let mediaItem = NSManagedObject(entity: entity, insertInto: managedContext)
        
        mediaItem.setValue(UUID(), forKey: "id")
        mediaItem.setValue(filePath, forKey: "filePath")
        mediaItem.setValue(fileName, forKey: "fileName")
        mediaItem.setValue(type, forKey: "mediaType")
        mediaItem.setValue(Date(), forKey: "createDate")
        
        do {
            try managedContext.save()
            completion(true)
        } catch let error as NSError {
            print("Could not save. \(error), \(error.userInfo)")
            completion(false)
        }
    }
    
    func fetchMediaItems() -> [Media] {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return [] }
        
        let managedContext = appDelegate.persistentContainer.viewContext
        let fetchRequest = NSFetchRequest<NSManagedObject>(entityName: "MediaItem")
        
        do {
            let items = try managedContext.fetch(fetchRequest)
            return items.map { Media(managedObject: $0) }
        } catch let error as NSError {
            print("Could not fetch. \(error), \(error.userInfo)")
            return []
        }
        
    }
    
    func deleteMediaItem(id: String, completion: @escaping (Bool) -> Void) {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            completion(false)
            return
        }
        
        let managedContext = appDelegate.persistentContainer.viewContext
        let fetchRequest = NSFetchRequest<NSManagedObject>(entityName: "MediaItem")
        fetchRequest.predicate = NSPredicate(format: "id == %@", id)
        
        do {
            let items = try managedContext.fetch(fetchRequest)
            if let itemToDelete = items.first {
                managedContext.delete(itemToDelete)
                try managedContext.save()
                completion(true)
            } else {
                completion(false)
            }
        } catch let error as NSError {
            print("Could not delete. \(error), \(error.userInfo)")
            completion(false)
        }
    }
    
}
