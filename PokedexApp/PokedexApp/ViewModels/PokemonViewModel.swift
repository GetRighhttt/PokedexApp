//
//  PokemonViewModel.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import Foundation
import SwiftUI

/// Loads the catalogue, filters it by name or number, and stores bookmark IDs in UserDefaults.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
final class ViewModel: ObservableObject {
    private let pokemonManager = PokemonManager()
    private let defaults: UserDefaults
    private static let savedPokemonKey = "savedPokemonIDs"
    
    @Published var pokemonList = [Pokemon]()
    @Published var searchText = ""
    @Published private(set) var savedPokemonIDs: Set<String>

    var savedPokemon: [Pokemon] {
        pokemonList.filter { savedPokemonIDs.contains($0.id) }
    }
    
    var filteredPokemon: [Pokemon] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return pokemonList }

        if let number = Int(query.hasPrefix("#") ? String(query.dropFirst()) : query) {
            return pokemonList.filter { $0.number == number }
        }

        return pokemonList.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.displayName.localizedCaseInsensitiveContains(query)
        }
    }
    
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        savedPokemonIDs = Set(defaults.stringArray(forKey: Self.savedPokemonKey) ?? [])
        pokemonList = pokemonManager.getPokemon()
    }

    func toggleSaved(_ pokemon: Pokemon) {
        var ids = savedPokemonIDs
        if ids.remove(pokemon.id) == nil {
            ids.insert(pokemon.id)
        }
        defaults.set(ids.sorted(), forKey: Self.savedPokemonKey)
        savedPokemonIDs = ids
    }

    
    func getDetails(pokemon: Pokemon) async throws -> PokemonDetail {
        try await pokemonManager.getDetailedPokemon(pokemon: pokemon)
    }
    func getMoveDetails(_ move: PokemonMove) async throws -> MoveDetail {
        try await pokemonManager.getMoveDetails(move)
    }

    func getEncounters(for pokemon: Pokemon) async throws -> [EncounterGame] {
        try await pokemonManager.getEncounters(for: pokemon)
    }

    func getEvolutionFamily(pokemon: Pokemon, details: PokemonDetail) async throws -> EvolutionStage {
        try await pokemonManager.getEvolutionFamily(pokemon: pokemon, details: details)
    }

}
