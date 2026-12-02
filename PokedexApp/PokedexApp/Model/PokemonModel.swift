//
//  PokemonModel.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import Foundation

struct PokemonPage : Codable {
    
    let count: Int
    let next: String
    let results: [Pokemon]
}

struct Pokemon: Codable, Identifiable, Hashable {
    let name: String
    let url: String

    var id: String { url }

    var number: Int? {
        url.split(separator: "/").last.flatMap { Int($0) }
    }

    var displayName: String {
        name.replacingOccurrences(of: "-", with: " ").capitalized
    }
    
    static var samplePokemon = Pokemon(name: "charmander",
                                       url: "https://pokeapi.co/api/v2/pokemon/4/")
}

struct PokemonDetail: Codable {
    let id: Int
    let height: Int
    let weight: Int
    let stats: [PokemonStats]
    let types: [PokemonTypes]
    let moves: [PokemonMove]
    let species: PokemonSpeciesReference
}

struct PokemonMove: Codable, Identifiable {
    let move: Reference

    var id: String { move.url }

    var displayName: String {
        move.name.replacingOccurrences(of: "-", with: " ").capitalized
    }

    struct Reference: Codable {
        let name: String
        let url: String
    }
}

struct PokemonStats: Codable {
    let base_stat: Int
    let effort: Int
    let stat: SpecificStat
}

struct SpecificStat: Codable {
    let name: String
    let url: String
}

struct PokemonTypes: Codable {
    let slot: Int
    let type: SpecificType
}

struct SpecificType: Codable {
    let name: String
    let url: String
}

struct PokemonSpeciesReference: Codable, Hashable {
    let name: String
    let url: String

    var displayName: String {
        name.replacingOccurrences(of: "-", with: " ").capitalized
    }
}

struct PokemonSpecies: Decodable {
    let evolutionChain: ChainReference?
    let varieties: [Variety]

    struct Variety: Decodable {
        let isDefault: Bool
        let pokemon: Pokemon
    }

    struct ChainReference: Decodable {
        let url: String
    }
}

struct EvolutionChain: Decodable {
    let chain: Link

    struct Link: Decodable {
        let species: PokemonSpeciesReference
        let evolvesTo: [Link]
        let evolutionDetails: [Requirement]

        var condition: String? {
            let labels = Set(evolutionDetails.map(\.label))
            if labels.count > 1 { return "Varies by game or form" }
            return labels.first
        }
    }

    struct Requirement: Decodable {
        let minLevel: Int?
        let item: PokemonSpeciesReference?
        let trigger: PokemonSpeciesReference?
        let knownMove: PokemonSpeciesReference?
        let heldItem: PokemonSpeciesReference?

        var label: String {
            if let item { return item.displayName }
            if let knownMove {
                let level = minLevel.map { "Lv. \($0)" } ?? "Level up"
                return "\(level) with \(knownMove.displayName)"
            }
            if trigger?.name == "trade", let heldItem { return "Trade holding \(heldItem.displayName)" }
            if let minLevel { return "Lv. \(minLevel)" }
            if trigger?.name == "trade" { return "Trade" }
            return "Special condition"
        }
    }
}

struct EvolutionStage: Identifiable {
    let species: PokemonSpeciesReference
    let pokemon: Pokemon?
    let stats: [PokemonStats]
    let condition: String?
    let children: [EvolutionStage]

    var id: String { species.url }
    var stages: [EvolutionStage] { [self] + children.flatMap(\.stages) }
    var leafCount: Int { max(1, children.reduce(0) { $0 + $1.leafCount }) }
}
