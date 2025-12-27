//
//  Persistence.swift
//  Dex
//
//  Created by Nishant Ranjan on 24/12/25.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()
    
    static var previewPokemon: Pokemon {
        let context = PersistenceController.preview.container.viewContext
        
        let fetchRequest: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        fetchRequest.fetchLimit = 1
        do {
            return try context.fetch(fetchRequest).first!
        } catch {
            fatalError("Couldn't fetch Pokemon: \(error)")
        }
    }

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
            let newPokemom = Pokemon(context: viewContext)
        newPokemom.id = 1
        newPokemom.name = "Bulbasaur"
        newPokemom.types = ["Grass", "Poison"]
        newPokemom.hp = 45
        newPokemom.attack = 49
        newPokemom.defense = 49
        newPokemom.specialAttack = 65
        newPokemom.specialDefense = 65
        newPokemom.speed = 45
        newPokemom.spriteURL = URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/6.png")
        newPokemom.shinyURL = URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/shiny/6.png")
       
        do {
            try viewContext.save()
        } catch {
            //let nsError = error as NSError
            //fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            print(error)
        }
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Dex")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        } else {
            container.persistentStoreDescriptions.first!.url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.nishant.DexGroup")!.appendingPathComponent("Dex.sqlite")
        }
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                //fatalError("Unresolved error \(error), \(error.userInfo)")
                print(error)
            }
        })
        container.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyStoreTrump
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}
