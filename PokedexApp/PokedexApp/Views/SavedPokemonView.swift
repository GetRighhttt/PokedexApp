//
//  SavedPokemonView.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 12/2/26.
//

import SwiftUI

/// Shows bookmarks from the shared catalogue and links them to the same detail screens.
///
/// - Author: Stefan Bayne
/// - Since: 2026-12-02
struct SavedPokemonView: View {
    @EnvironmentObject private var viewModel: ViewModel

    var body: some View {
        Group {
            if viewModel.savedPokemon.isEmpty {
                emptyState
            } else {
                List(viewModel.savedPokemon) { pokemon in
                    NavigationLink(value: pokemon) {
                        savedRow(pokemon)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color("GuidePaper"))
            }
        }
        .navigationTitle("Saved")
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "bookmark")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("No saved Pokémon yet")
                .font(.headline)
            Text("Tap the bookmark on a Pokémon’s detail screen to save it here.")
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("GuidePaper"))
    }

    private func savedRow(_ pokemon: Pokemon) -> some View {
        HStack(spacing: 12) {
            PokemonArtwork(pokemon: pokemon)
                .frame(width: 40, height: 40)
                .padding(4)
                .background(Color("GuideSage"), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(pokemon.displayName)
                    .font(.body.weight(.semibold))
                if let number = pokemon.number {
                    Text(String(format: "#%03d", number))
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Number \(number)")
                }
            }
        }
        .padding(.vertical, 3)
    }
}
