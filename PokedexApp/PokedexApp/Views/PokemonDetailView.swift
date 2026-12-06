//
//  PokemonDetailView.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import SwiftUI

/// Loads an entry's stats and connects it to moves, evolution, and catch locations.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
struct PokemonDetailView: View {
    @EnvironmentObject private var viewModel: ViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let pokemon: Pokemon

    @State private var state = LoadState.loading
    @State private var loadAttempt = 0
    @State private var showSprite = false

    private enum LoadState {
        case loading
        case loaded(PokemonDetail)
        case failed
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                artworkWithCry

                switch state {
                case .loading:
                    ProgressView("Loading Pokémon details")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                case .loaded(let details):
                    measurements(details)
                    movesLink(details.moves)
                    NavigationLink {
                        PokemonEvolutionView(pokemon: pokemon, details: details)
                    } label: {
                        detailLinkLabel("Evolution", icon: "point.topleft.down.to.point.bottomright.curvepath")
                    }
                    NavigationLink {
                        PokemonEncountersView(pokemon: pokemon)
                    } label: {
                        detailLinkLabel("Where to catch", icon: "mappin.circle")
                    }
                    if !details.stats.isEmpty {
                        baseStats(details.stats)
                    }
                case .failed:
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Pokémon details couldn’t load.")
                        Button("Try again") { loadAttempt += 1 }
                            .buttonStyle(.bordered)
                    }
                }

                Button {
                    showSprite = true
                } label: {
                    Label("View artwork and sprites", systemImage: "photo")
                        .frame(minHeight: 44)
                }
            }
            .frame(maxWidth: 600)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(Color("GuidePaper"))
        .navigationTitle(pokemon.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .task(id: loadAttempt) { await loadDetails() }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                bookmarkButton
            }
        }
        .sheet(isPresented: $showSprite) {
            BottomSheetView(pokemon: pokemon)
                .presentationDetents([.medium, .large])
        }
    }

    private var bookmarkButton: some View {
        let isSaved = viewModel.savedPokemonIDs.contains(pokemon.id)

        return Button {
            viewModel.toggleSaved(pokemon)
        } label: {
            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
        }
        .accessibilityLabel(isSaved ? "Remove from Saved" : "Save Pokémon")
    }

    @ViewBuilder
    private var artworkWithCry: some View {
        if #available(iOS 18.4, *) {
            PokemonCryArtwork(url: cryURL, pokemonName: pokemon.displayName) {
                artwork
            }
        } else {
            artwork
        }
    }

    private var cryURL: URL? {
        guard case .loaded(let details) = state,
              let url = details.cries?.playbackURL,
              url.scheme == "https" else { return nil }
        return url
    }

    private var artwork: some View {
        ZStack(alignment: .topLeading) {
            SpecimenPlate(number: pokemon.number)

            PokemonArtwork(pokemon: pokemon, animatesLanding: true)
                .frame(width: 180, height: 180)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityHidden(true)

            if let number = pokemon.number {
                Text(String(format: "#%03d", number))
                    .font(.subheadline.monospaced().weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Number \(number)")
                    .padding(16)
            }
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func measurements(_ details: PokemonDetail) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 8))

        return VStack(alignment: .leading, spacing: 12) {
            layout {
                ForEach(details.types.sorted { $0.slot < $1.slot }, id: \.slot) { entry in
                    Text(entry.type.name.capitalized)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color("GuideSage"), in: Capsule())
                }
            }

            layout {
                measurement("Height", value: details.height, unit: "m")
                measurement("Weight", value: details.weight, unit: "kg")
            }
            .padding(16)
            .background(Color("GuidePanel"), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private func measurement(_ label: String, value: Int, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("\((Double(value) / 10).formatted()) \(unit)")
                .font(.title3.monospacedDigit().weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func movesLink(_ moves: [PokemonMove]) -> some View {
        NavigationLink {
            PokemonMovesView(pokemonName: pokemon.displayName, moves: moves)
        } label: {
            detailLinkLabel("Moves", icon: "list.bullet", count: moves.count)
                .accessibilityValue(Text(moves.count, format: .number))
        }
    }

    private func detailLinkLabel(_ title: String, icon: String, count: Int? = nil) -> some View {
        HStack {
            Label(title, systemImage: icon)
                .font(.headline)
            Spacer()
            if let count {
                Text(count, format: .number)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(Color("GuidePanel"), in: RoundedRectangle(cornerRadius: 16))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }

    private func baseStats(_ stats: [PokemonStats]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Base stats")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            ForEach(stats, id: \.stat.name) { entry in
                let name = entry.stat.name == "hp"
                    ? "HP"
                    : entry.stat.name.replacingOccurrences(of: "-", with: " ").capitalized
                VStack(spacing: 5) {
                    LabeledContent(name) {
                        Text(entry.base_stat, format: .number)
                            .monospacedDigit()
                    }
                    ProgressView(value: Double(entry.base_stat), total: 255)
                        .tint(Color("GuideInk"))
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(16)
        .background(Color("GuidePanel"), in: RoundedRectangle(cornerRadius: 16))
    }

    @MainActor private func loadDetails() async {
        state = .loading
        do {
            let details = try await viewModel.getDetails(pokemon: pokemon)
            try Task.checkCancellation()
            state = .loaded(details)
        } catch {
            if !Task.isCancelled {
                state = .failed
            }
        }
    }
}

struct PokemonDetailView_Previews: PreviewProvider {
    static var previews: some View {
        PokemonDetailView(pokemon: Pokemon.samplePokemon)
            .environmentObject(ViewModel())
    }
}
