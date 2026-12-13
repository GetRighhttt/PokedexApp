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
        let details = await evolutionDetails(
            for: link.species, currentPokemon: currentPokemon, currentDetails: currentDetails
        )
        try Task.checkCancellation()
        let children = try await resolveChildren(
            link.evolvesTo, currentPokemon: currentPokemon, currentDetails: currentDetails
        )
        return EvolutionStage(species: link.species, pokemon: details.pokemon, stats: details.stats,
                              condition: link.condition, children: children)
    }

    /// Uses the selected Pokémon's loaded details and tolerates unavailable details for other stages.
    private func evolutionDetails(
        for speciesReference: PokemonSpeciesReference, currentPokemon: Pokemon, currentDetails: PokemonDetail
    ) async -> (pokemon: Pokemon?, stats: [PokemonStats]) {
        let pokemon: Pokemon?
        let stats: [PokemonStats]
        if speciesReference.url == currentDetails.species.url {
            pokemon = currentPokemon
            stats = currentDetails.stats
        } else {
            let species: PokemonSpecies? = try? await fetch(speciesReference.url, convertKeys: true)
            pokemon = species?.varieties.first(where: \.isDefault)?.pokemon
            if let pokemon {
                stats = (try? await getDetailedPokemon(pokemon: pokemon))?.stats ?? []
            } else {
                stats = []
            }
        }
        return (pokemon, stats)
    }

    /// Runs sibling branches concurrently and restores their source order after completion.
    private func resolveChildren(
        _ links: [EvolutionChain.Link], currentPokemon: Pokemon, currentDetails: PokemonDetail
    ) async throws -> [EvolutionStage] {
        try await withThrowingTaskGroup(of: (Int, EvolutionStage).self) { group in
            for (index, child) in links.enumerated() {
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
