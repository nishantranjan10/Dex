//
//  ContentView.swift
//  Dex
//
//  Created by Nishant Ranjan on 24/12/25.
//

import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest<Pokemon>(sortDescriptors: []) private var all
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(key: "id", ascending: true)],
        animation: .default
    )
    private var pokedex: FetchedResults<Pokemon>
    
    @State private var searchText = ""
    @State private var filterByFavorites = false
    
    let fetcher = FetchService()
    
    private var dynamicPredicate: NSPredicate {
        
        var predicates: [NSPredicate] = []
        // Search predicate
        if !searchText.isEmpty {
            let namePredicate = NSPredicate(format: "name CONTAINS[cd] %@", searchText)
            predicates.append(namePredicate)
        }
        // Filter by fevorite predicate
        if filterByFavorites {
            let favoritePredicate = NSPredicate(format: "favorite == %d", true)
            predicates.append(favoritePredicate)
        }
        
        // Combine predicate
        
        return NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
    }

    var body: some View {
        
        if all.isEmpty {
            ContentUnavailableView {
                Label("No Pokemon", image: .nopokemon)
            } description: {
                Text("There is no Pokemon available. Please try again later.")
            } actions: {
                Button("Fetch Pokemon", systemImage: "antenna.radiowaves.left.and.right") {
                    getPokemon(from: 1)
                }
                .buttonStyle(.borderedProminent)
            }
        } else {
            NavigationStack {
                
                List {
                    Section {
                        ForEach(pokedex) { pokemon in
                            NavigationLink(value: pokemon) {
                                if pokemon.sprite == nil {
                                    AsyncImage(url: pokemon.spriteURL) { image in
                                        image
                                            .resizable()
                                            .scaledToFit()
                                    } placeholder: {
                                        ProgressView()
                                    }
                                    .frame(width: 100, height: 100)
                                } else {
                                    pokemon.spriteImage
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 100, height: 100)
                                }
                                
                                VStack(alignment: .leading) {
                                    HStack {
                                        Text(pokemon.name!.capitalized)
                                            .fontWeight(.bold)
                                        
                                        if pokemon.favorite {
                                            Image(systemName: "star.fill")
                                                .foregroundColor(.yellow)
                                        }
                                    }
                                    
                                    
                                    HStack {
                                        ForEach(pokemon.types!, id: \.self) { type in
                                            Text(type.capitalized)
                                                .font(.subheadline)
                                                .fontWeight(.semibold)
                                                .foregroundStyle(.black)
                                                .padding(.horizontal, 13)
                                                .padding(.vertical, 5)
                                                .background(Color(type.description.capitalized))
                                                .clipShape(.capsule)
                                            
                                        }
                                    }
                                    // HStack
                                }
                            } .swipeActions(edge: .leading) {
                                Button(pokemon.favorite ? "Remove From Favorites" : "Add to Favorites", systemImage: "star") {
                                    pokemon.favorite.toggle()
                                    
                                    do {
                                        try viewContext.save()
                                    } catch {
                                        print(error)
                                    }
                                }
                                .tint(pokemon.favorite ? .gray : .yellow)
                            }
                        }
                    } // Section
                    footer: {
                        if all.count < 151 {
                            ContentUnavailableView {
                                Label("Missing Pokemon", image: .nopokemon)
                            } description: {
                                Text("The Fetch was intrupted. \n Fetch the rest items.")
                            } actions: {
                                Button("Fetch Pokemon", systemImage: "antenna.radiowaves.left.and.right") {
                                    getPokemon(from: pokedex.count + 1)
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                    // footer
                }
                .navigationBarTitle("Pokedex")
                // List
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Find a Pokémon"
                )
                
                .autocorrectionDisabled()
                .onChange(of: searchText) {
                    pokedex.nsPredicate = self.dynamicPredicate
                }
                .onChange(of: filterByFavorites) {
                    pokedex.nsPredicate = self.dynamicPredicate
                }
                .navigationDestination(for: Pokemon.self, destination: { pokemon in
                    //Text(pokemon.name ?? "No Name")
                    PokemonDetail().environmentObject(pokemon)
                })
                // List
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            filterByFavorites.toggle()
                        } label: {
                            Label("Filter By Favorites", systemImage: filterByFavorites ? "star.fill" :"star")
                        }
                        .tint(.yellow)
                    }
                }
            }
        }
    }
    
    private func getPokemon(from id: Int) {
        Task {
            for i in id..<152 {
                
                do {
                    let fetchPokemon = try await fetcher.fetchPokemon(i)
                    let pokemon = Pokemon(context: viewContext)
                    pokemon.id = fetchPokemon.id
                    pokemon.name = fetchPokemon.name
                    pokemon.types = fetchPokemon.types
                    pokemon.hp = fetchPokemon.hp
                    pokemon.attack = fetchPokemon.attack
                    pokemon.defense = fetchPokemon.defense
                    pokemon.specialAttack = fetchPokemon.specialAttack
                    pokemon.specialDefense = fetchPokemon.specialDefense
                    pokemon.speed = fetchPokemon.speed
                    pokemon.spriteURL = fetchPokemon.spriteURL
                    pokemon.shinyURL = fetchPokemon.shinyURL
                    pokemon.sprite = try await URLSession.shared.data(from: fetchPokemon.spriteURL).0
                    pokemon.shiny = try await URLSession.shared.data(from: fetchPokemon.shinyURL).0
                    
                    try viewContext.save()
                }
                catch {
                    print(error)
                }
            }
            storeSprites()
        }
    }
    
    private func storeSprites() {
        Task {
            for pokemon in all {
                do {
                    pokemon.sprite = try await URLSession.shared.data(from: pokemon.spriteURL!).0
                    pokemon.shiny = try await URLSession.shared.data(from: pokemon.shinyURL!).0
                    try viewContext.save()
                    
                    print("Sprite Stored: \(pokemon.id): \(pokemon.name!.capitalized)")
                }
                catch {
                    print(error)
                }
            }
        }
    }
}

#Preview {
    ContentView().environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
