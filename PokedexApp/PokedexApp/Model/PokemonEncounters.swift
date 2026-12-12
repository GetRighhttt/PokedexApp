//
//  PokemonEncounters.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 12/2/26.
//

import Foundation

/// Decodes locations and version-specific encounter details from PokéAPI.
///
/// - Author: Stefan Bayne
/// - Since: 2026-12-02
struct PokemonEncounterArea: Decodable {
    let locationArea: PokemonSpeciesReference
    let versionDetails: [VersionDetails]

    struct VersionDetails: Decodable {
        let version: PokemonSpeciesReference
        let maxChance: Int?
        let encounterDetails: [Encounter]
    }

    struct Encounter: Decodable {
        let minLevel: Int
        let maxLevel: Int
        let method: PokemonSpeciesReference
        let conditionValues: [PokemonSpeciesReference]
    }
}

/// Groups encounter locations by game version for the version picker.
struct EncounterGame: Identifiable {
    let version: PokemonSpeciesReference
    var locations: [Location]

    var id: String { version.name }

    var displayName: String {
        let words = version.name.split(separator: "-")
        if words.count > 1,
           let baseGame = words.last,
           baseGame == "sword" || baseGame == "shield" {
            let expansion = words.dropLast().joined(separator: " ").capitalized
            return "\(baseGame.capitalized) · \(expansion)"
        }
        return version.displayName
    }

    struct Location: Identifiable {
        let area: PokemonSpeciesReference
        let maxChance: Int?
        let methods: [Method]

        var id: String { area.url }
    }

    struct Method: Identifiable {
        let id: String
        let name: String
        let conditions: [String]
        let minLevel: Int
        let maxLevel: Int

        var levelText: String? {
            guard minLevel > 0, maxLevel >= minLevel else { return nil }
            return minLevel == maxLevel ? "Lv. \(minLevel)" : "Lv. \(minLevel)–\(maxLevel)"
        }
    }

    static func grouped(from areas: [PokemonEncounterArea]) -> [EncounterGame] {
        var games: [String: EncounterGame] = [:]

        for area in areas {
            for detail in area.versionDetails {
                let encountersByMethod = Dictionary(grouping: detail.encounterDetails) { encounter in
                    [encounter.method.name] + encounter.conditionValues.map(\.name).sorted()
                }
                let methods = encountersByMethod.compactMap { key, encounters -> Method? in
                    guard let first = encounters.first,
                          let minLevel = encounters.map(\.minLevel).min(),
                          let maxLevel = encounters.map(\.maxLevel).max() else { return nil }
                    return Method(id: key.joined(separator: "|"),
                                  name: methodName(first.method),
                                  conditions: first.conditionValues.map(\.displayName).sorted(),
                                  minLevel: minLevel, maxLevel: maxLevel)
                }.sorted { $0.id.localizedStandardCompare($1.id) == .orderedAscending }

                let location = Location(area: area.locationArea, maxChance: detail.maxChance, methods: methods)
                games[detail.version.name, default: EncounterGame(version: detail.version, locations: [])]
                    .locations.append(location)
            }
        }

        return games.values.map { game in
            EncounterGame(version: game.version, locations: game.locations.sorted { lhs, rhs in
                lhs.area.displayName.localizedStandardCompare(rhs.area.displayName) == .orderedAscending
            })
        }.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

    private static func methodName(_ method: PokemonSpeciesReference) -> String {
        switch method.name {
        case "walk":     return "Walking"
        case "surf":     return "Surfing"
        case "rock-smash": return "Rock Smash"
        case "gift-egg": return "Gift Egg"
        default:         return method.displayName
        }
    }
}
