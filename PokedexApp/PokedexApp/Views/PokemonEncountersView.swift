//
//  PokemonEncountersView.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 12/2/26.
//

import SwiftUI

/// Loads reported catch locations and filters them by the selected game.
///
/// - Author: Stefan Bayne
/// - Since: 2026-12-02
struct PokemonEncountersView: View {
    @EnvironmentObject private var viewModel: ViewModel

    let pokemon: Pokemon

    @State private var state = LoadState.loading
    @State private var selectedGameID = ""
    @State private var attempt = 0

    private enum LoadState {
        case loading
        case loaded([EncounterGame])
        case failed
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(pokemon.displayName)
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)

                switch state {
                case .loading:
                    ProgressView("Loading encounters")
                case .loaded(let games):
                    if let selected = games.first(where: { $0.id == selectedGameID }) {
                        encounterList(games: games, selected: selected)
                    } else {
                        Label("No encounter records available", systemImage: "mappin.slash")
                            .font(.headline)
                        Text("PokéAPI may be missing data for this Pokémon or your game.")
                            .foregroundStyle(.secondary)
                    }
                case .failed:
                    Text("Encounter details couldn’t load.")
                    Button("Try again") { attempt += 1 }
                        .buttonStyle(.bordered)
                }
            }
            .padding(20)
            .frame(maxWidth: 600, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(Color("GuideInk"))
        .background(Color("GuidePaper"))
        .navigationTitle("Where to catch")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: attempt) { await loadEncounters() }
    }

    @ViewBuilder
    private func encounterList(games: [EncounterGame], selected: EncounterGame) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Game version")
                .font(.subheadline.weight(.semibold))

            Picker("Game version", selection: $selectedGameID) {
                ForEach(games) { game in
                    Text(game.displayName).tag(game.id)
                }
            }
            .pickerStyle(.menu)
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .background(Color("GuideSage"), in: RoundedRectangle(cornerRadius: 8))

            Text("Only versions with PokéAPI encounter records are listed.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        LazyVStack(spacing: 10) {
            ForEach(selected.locations) { location in
                locationCard(location)
            }
        }
    }

    private func locationCard(_ location: EncounterGame.Location) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(location.area.displayName, systemImage: "mappin")
                .font(.system(.headline, design: .serif))
                .accessibilityAddTraits(.isHeader)

            ForEach(location.methods) { method in
                VStack(alignment: .leading, spacing: 3) {
                    Text([method.name, method.levelText].compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline)

                    if !method.conditions.isEmpty {
                        Text(method.conditions.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            if let rate = location.maxChance, (1...100).contains(rate) {
                Text("Up to \(rate)% encounter rate")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("GuidePanel"), in: RoundedRectangle(cornerRadius: 12))
    }

    @MainActor
    private func loadEncounters() async {
        state = .loading
        do {
            let games = try await viewModel.getEncounters(for: pokemon)
            try Task.checkCancellation()
            selectedGameID = games.first?.id ?? ""
            state = .loaded(games)
        } catch {
            if !Task.isCancelled { state = .failed }
        }
    }
}
