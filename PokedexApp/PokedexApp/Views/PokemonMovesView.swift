//
//  PokemonMovesView.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 12/2/26.
//

import SwiftUI

/// Lists a Pokémon's moves and loads the selected move's details for the sheet.
///
/// - Author: Stefan Bayne
/// - Since: 2026-12-02
struct PokemonMovesView: View {
    let pokemonName: String
    @State private var selectedMove: PokemonMove?
    private let moves: [PokemonMove]

    init(pokemonName: String, moves: [PokemonMove]) {
        self.pokemonName = pokemonName
        self.moves = moves.sorted {
            $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending
        }
    }

    var body: some View {
        List {
            Section(pokemonName) {
                if moves.isEmpty {
                    Text("No moves listed.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(moves) { move in
                        Button {
                            selectedMove = move
                        } label: {
                            HStack {
                                Text(move.displayName)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color("GuidePaper"))
        .navigationTitle("Moves")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedMove) { move in
            MoveDetailSheet(move: move)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct MoveDetailSheet: View {
    @EnvironmentObject private var viewModel: ViewModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @State private var state = LoadState.loading
    @State private var attempt = 0

    let move: PokemonMove

    private enum LoadState {
        case loading
        case loaded(MoveDetail)
        case failed
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline) {
                    Text(move.displayName)
                        .font(.system(.title, design: .serif, weight: .bold))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Done") { dismiss() }
                        .frame(minHeight: 44)
                }

                switch state {
                case .loading:
                    ProgressView("Loading move")
                case .loaded(let detail):
                    moveInformation(detail)
                case .failed:
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Move details couldn’t load.")
                        Button("Try again") { attempt += 1 }
                            .buttonStyle(.bordered)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Color("GuideInk"))
        .background(Color("GuidePaper").ignoresSafeArea())
        .task(id: attempt) { await loadMove() }
    }

    private func moveInformation(_ detail: MoveDetail) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))

        return VStack(alignment: .leading, spacing: 16) {
            Text("\(detail.type.displayName) · \(detail.damageClass.displayName)")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color("GuideSage"), in: Capsule())

            layout {
                metric("Power", detail.power.map(String.init))
                metric("Accuracy", detail.accuracy.map { "\($0)%" })
                metric("PP", detail.pp.map(String.init))
            }

            if let summary = detail.summary {
                Text(summary)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func metric(_ title: String, _ value: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value ?? "—")
                .font(.title3.monospacedDigit().weight(.semibold))
                .accessibilityLabel(value ?? "Unavailable")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color("GuidePanel"), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }

    @MainActor
    private func loadMove() async {
        state = .loading
        do {
            let detail = try await viewModel.getMoveDetails(move)
            try Task.checkCancellation()
            state = .loaded(detail)
        } catch {
            if !Task.isCancelled { state = .failed }
        }
    }
}
