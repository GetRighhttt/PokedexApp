//
//  DataManager.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import Foundation

/// Loads the bundled Pokédex and fetches detail, move, encounter, and evolution data from PokéAPI.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
class PokemonManager: ObservableObject {
    
    func getPokemon() -> [Pokemon] {
        
        let data: PokemonPage = Bundle.main.decode(file: "pokemon.json")
        let pokemon: [Pokemon] = data.results
        
        return pokemon
    }
    
    func getDetailedPokemon(pokemon: Pokemon) async throws -> PokemonDetail {
        try await fetch(pokemon.url)
    }

    func getMoveDetails(_ move: PokemonMove) async throws -> MoveDetail {
        try await fetch(move.move.url, convertKeys: true)
    }

    func getEncounters(for pokemon: Pokemon) async throws -> [EncounterGame] {
        guard let url = URL(string: pokemon.url) else { throw URLError(.badURL) }
        let endpoint = url.appendingPathComponent("encounters").absoluteString
        let areas: [PokemonEncounterArea] = try await fetch(endpoint, convertKeys: true)
        return EncounterGame.grouped(from: areas)
    }

    func getEvolutionFamily(pokemon: Pokemon, details: PokemonDetail) async throws -> EvolutionStage {
        let species: PokemonSpecies = try await fetch(details.species.url, convertKeys: true)
        guard let chainURL = species.evolutionChain?.url else {
            return EvolutionStage(species: details.species, pokemon: pokemon, stats: details.stats,
                                  condition: nil, children: [])
        }
        let chain: EvolutionChain = try await fetch(chainURL, convertKeys: true)
        return try await resolve(chain.chain, currentPokemon: pokemon, currentDetails: details)
    }

    /// Resolves the evolution branches concurrently and restores the API order before displaying them.
    private func resolve(_ link: EvolutionChain.Link, currentPokemon: Pokemon,
                         currentDetails: PokemonDetail) async throws -> EvolutionStage {
        let pokemon: Pokemon?
        let stats: [PokemonStats]
        if link.species.url == currentDetails.species.url {
            pokemon = currentPokemon
            stats = currentDetails.stats
        } else {
            let species: PokemonSpecies? = try? await fetch(link.species.url, convertKeys: true)
            pokemon = species?.varieties.first(where: \.isDefault)?.pokemon
            if let pokemon {
                stats = (try? await getDetailedPokemon(pokemon: pokemon))?.stats ?? []
            } else {
                stats = []
            }
        }
        try Task.checkCancellation()

        let children = try await withThrowingTaskGroup(of: (Int, EvolutionStage).self) { group in
            for (index, child) in link.evolvesTo.enumerated() {
                group.addTask {
                    let stage = try await self.resolve(child, currentPokemon: currentPokemon,
                                                       currentDetails: currentDetails)
                    return (index, stage)
                }
            }

            var ordered: [(Int, EvolutionStage)] = []
            for try await child in group { ordered.append(child) }
            return ordered.sorted { $0.0 < $1.0 }.map(\.1)
        }
        return EvolutionStage(species: link.species, pokemon: pokemon, stats: stats,
                              condition: link.condition, children: children)
    }

    private func fetch<T: Decodable>(_ address: String, convertKeys: Bool = false) async throws -> T {
        guard let url = URL(string: address) else { throw URLError(.badURL) }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoder = JSONDecoder()
        if convertKeys { decoder.keyDecodingStrategy = .convertFromSnakeCase }
        return try decoder.decode(T.self, from: data)
    }
}
