//
//  PokemonEvolutionView.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 12/2/26.
//

import SwiftUI

/// Lets users select a stage in the evolution tree, compare stats, and open that stage's detail page.
///
/// - Author: Stefan Bayne
/// - Since: 2026-12-02
struct PokemonEvolutionView: View {
    @EnvironmentObject private var viewModel: ViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    let pokemon: Pokemon
    let details: PokemonDetail

    @State private var family: EvolutionStage?
    @State private var selectedID: String?
    @State private var playsSprite = false
    @State private var loadFailed = false
    @State private var attempt = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let family {
                    evolutionContent(family)
                } else if loadFailed {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("The evolution family couldn’t load.")
                        Button("Try again") { attempt += 1 }
                            .buttonStyle(.bordered)
                    }
                } else {
                    ProgressView("Loading evolution family")
                }
            }
            .frame(maxWidth: 600)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background(Color("GuidePaper"))
        .navigationTitle("Evolution")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: attempt) { await loadFamily() }
    }

    private func evolutionContent(_ family: EvolutionStage) -> some View {
        let stages = family.stages
        let selected = stages.first { $0.id == selectedID } ?? family

        return VStack(alignment: .leading, spacing: 22) {
            preview(selected)
            if family.children.isEmpty {
                Label("This Pokémon has no evolutions.", systemImage: "leaf")
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Evolution tree")
                        .font(.system(.title3, design: .serif, weight: .bold))
                        .accessibilityAddTraits(.isHeader)
                    ViewThatFits(in: .horizontal) {
                        tree(family).fixedSize(horizontal: true, vertical: false)
                            .frame(maxWidth: .infinity)
                        ScrollView(.horizontal) { tree(family) }
                    }
                }
                EvolutionStatsChart(stages: stages, selectedID: selected.id)
            }
        }
    }

    private func tree(_ root: EvolutionStage) -> some View {
        let stages = root.stages
        let selection = selectedID ?? root.id

        return Group {
            if !typeSize.isAccessibilitySize && stages.count <= 3 &&
                stages.allSatisfy({ $0.children.count <= 1 && ($0.condition?.count ?? 0) < 10 }) {
                HStack(spacing: 4) {
                    ForEach(stages) { stage in
                        if let condition = stage.condition {
                            VStack(spacing: 4) {
                                Text(condition)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Image(systemName: "arrow.right")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                        }
                        EvolutionStageButton(stage: stage, isSelected: stage.id == selection) {
                            selectedID = stage.id
                        }
                        .frame(width: 68)
                    }
                }
            } else {
                EvolutionBranch(stage: root, selectedID: selection) { selectedID = $0 }
            }
        }
    }

    private func preview(_ stage: EvolutionStage) -> some View {
        VStack(spacing: 6) {
            if let entry = stage.pokemon, stage.id != details.species.url {
                NavigationLink {
                    PokemonDetailView(pokemon: entry)
                } label: {
                    previewContent(stage, opensDetails: true)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("View \(entry.displayName) details")
            } else {
                previewContent(stage)
            }

            if stage.pokemon != nil && !reduceMotion {
                Button {
                    playsSprite.toggle()
                } label: {
                    Label(playsSprite ? "Show artwork" : "Play sprite",
                          systemImage: playsSprite ? "photo" : "play.fill")
                        .frame(minHeight: 44)
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background {
            SpecimenPlate(number: stage.pokemon?.number)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }

    private func previewContent(_ stage: EvolutionStage, opensDetails: Bool = false) -> some View {
        VStack(spacing: 6) {
            if let pokemon = stage.pokemon {
                if playsSprite && !reduceMotion {
                    SpritePreview(pokemon: pokemon, showsArtworkFallback: true)
                        .id(pokemon.id)
                } else {
                    HomeArtwork(pokemon: pokemon)
                        .frame(width: 140, height: 140)
                        .accessibilityHidden(true)
                }
            } else {
                Image(systemName: "photo")
                    .font(.title)
                    .foregroundStyle(.secondary)
                    .frame(height: 140)
                    .accessibilityLabel("Artwork unavailable")
            }

            HStack {
                Text(stage.pokemon?.displayName ?? stage.species.displayName)
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                if opensDetails {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    @MainActor
    private func loadFamily() async {
        guard family == nil else { return }
        loadFailed = false
        do {
            let result = try await viewModel.getEvolutionFamily(pokemon: pokemon, details: details)
            try Task.checkCancellation()
            selectedID = details.species.url
            family = result
        } catch {
            if !Task.isCancelled { loadFailed = true }
        }
    }
}

private struct EvolutionBranch: View {
    let stage: EvolutionStage
    let selectedID: String
    let select: (String) -> Void
    @ScaledMetric(relativeTo: .caption) private var slotWidth = 104.0

    var body: some View {
        VStack(spacing: 0) {
            if let condition = stage.condition {
                Text(condition)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 3)
                    .padding(.vertical, 4)
            }

            EvolutionStageButton(stage: stage, isSelected: stage.id == selectedID) {
                select(stage.id)
            }
            .frame(width: slotWidth - 8)

            if !stage.children.isEmpty {
                connectors
                HStack(alignment: .top, spacing: 0) {
                    ForEach(stage.children) { child in
                        EvolutionBranch(stage: child, selectedID: selectedID, select: select)
                    }
                }
            }
        }
        .frame(width: Double(stage.leafCount) * slotWidth)
    }

    private var connectors: some View {
        Canvas { context, size in
            let unit = size.width / Double(stage.leafCount)
            let middle = size.height / 2
            let path = Path { path in
                var left = 0.0
                for child in stage.children {
                    let width = Double(child.leafCount) * unit
                    let target = left + width / 2
                    path.move(to: CGPoint(x: size.width / 2, y: 0))
                    path.addLine(to: CGPoint(x: size.width / 2, y: middle))
                    path.addLine(to: CGPoint(x: target, y: middle))
                    path.addLine(to: CGPoint(x: target, y: size.height))
                    left += width
                }
            }
            context.stroke(path, with: .color(Color("GuideInk").opacity(0.45)), lineWidth: 1)
        }
        .frame(height: 20)
        .accessibilityHidden(true)
    }
}

private struct EvolutionStageButton: View {
    let stage: EvolutionStage
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(stage.species.displayName)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Color(isSelected ? "GuideSage" : "GuidePanel"),
                            in: RoundedRectangle(cornerRadius: 9))
                .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("evolution-stage-\(stage.species.name)")
    }
}

private struct EvolutionStatsChart: View {
    let stages: [EvolutionStage]
    let selectedID: String
    @ScaledMetric(relativeTo: .caption) private var columnWidth = 76.0

    private let rows = [("HP", "hp"), ("Attack", "attack"), ("Defense", "defense"), ("Speed", "speed")]

    private var scale: Int {
        max(150, stages.flatMap(\.stats).filter { stat in rows.contains { $0.1 == stat.stat.name } }
            .map(\.base_stat).max() ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Base stats")
                .font(.system(.title3, design: .serif, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            Text("Shared scale · 0–\(scale)")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Stat").frame(minHeight: 42)
                    ForEach(rows, id: \.1) { row in
                        Text(row.0).frame(minHeight: 38)
                    }
                }
                .font(.caption.weight(.semibold))

                ViewThatFits(in: .horizontal) {
                    columns.fixedSize(horizontal: true, vertical: false)
                    ScrollView(.horizontal) { columns }
                }
            }

            if stages.contains(where: { $0.stats.isEmpty }) {
                Text("Some stats are unavailable.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color("GuidePanel"), in: RoundedRectangle(cornerRadius: 16))
    }

    private var columns: some View {
        HStack(alignment: .top, spacing: 4) {
            ForEach(stages) { stage in
                VStack(alignment: .leading, spacing: 0) {
                    Text(stage.species.displayName)
                        .font(.caption.weight(.semibold))
                        .lineLimit(2)
                        .frame(minHeight: 42, alignment: .leading)
                    ForEach(rows, id: \.1) { row in
                        let value = stage.stats.first { $0.stat.name == row.1 }?.base_stat
                        VStack(alignment: .leading, spacing: 2) {
                            Text(value.map(String.init) ?? "–")
                                .monospacedDigit()
                            if let value {
                                ProgressView(value: Double(value), total: Double(scale))
                                    .tint(Color("GuideInk"))
                                    .accessibilityHidden(true)
                            }
                        }
                        .font(.caption)
                        .frame(minHeight: 38)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(stage.species.displayName), \(row.0)")
                        .accessibilityValue(value.map(String.init) ?? "Unavailable")
                    }
                }
                .padding(.horizontal, 4)
                .frame(width: columnWidth)
                .background(Color("GuideSage").opacity(stage.id == selectedID ? 1 : 0),
                            in: RoundedRectangle(cornerRadius: 8))
                .accessibilityIdentifier("evolution-stats-\(stage.species.name)")
            }
        }
    }
}
