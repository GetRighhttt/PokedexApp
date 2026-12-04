//
//  PokemonModel.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import Foundation

/// Decodes the results wrapper used by the bundled catalogue.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
struct PokemonPage : Codable {
    
    let count: Int
    let next: String
    let results: [Pokemon]
}

/// Identifies an entry by its PokéAPI URL so catalogue order can differ from Pokédex number.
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

/// Decodes the types, stats, moves, and species reference for a single Pokémon.
struct PokemonDetail: Codable {
    let id: Int
    let height: Int
    let weight: Int
    let stats: [PokemonStats]
    let types: [PokemonTypes]
    let moves: [PokemonMove]
    let species: PokemonSpeciesReference
    let cries: Cries?

    struct Cries: Codable {
        let latest: URL?
        let legacy: URL?

        var playbackURL: URL? { latest ?? legacy }
    }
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

/// Holds a resolved evolution tree node that can still display its species when detail data is unavailable.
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

/// Decodes the move statistics and flavor text shown on the move sheet.
struct MoveDetail: Decodable {
    let type: PokemonSpeciesReference
    let damageClass: PokemonSpeciesReference
    let power: Int?
    let accuracy: Int?
    let pp: Int?
    let effectChance: Int?
    let effectEntries: [Effect]
    let flavorTextEntries: [FlavorText]

    struct Effect: Decodable {
        let language: PokemonSpeciesReference
        let shortEffect: String
    }

    struct FlavorText: Decodable {
        let language: PokemonSpeciesReference
        let flavorText: String
    }

    var summary: String? {
        if let text = effectEntries.first(where: { $0.language.name == "en" })?.shortEffect {
            if let effectChance {
                return Self.singleLine(text.replacingOccurrences(of: "$effect_chance", with: String(effectChance)))
            }
            if !text.contains("$effect_chance") { return Self.singleLine(text) }
        }
        return flavorTextEntries.last(where: { $0.language.name == "en" })
            .map { Self.singleLine($0.flavorText) }
    }

    private static func singleLine(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
