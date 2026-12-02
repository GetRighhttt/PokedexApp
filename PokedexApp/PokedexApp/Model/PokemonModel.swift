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
