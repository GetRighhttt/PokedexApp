//
//  PokemonView.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import SwiftUI

/// Presents the featured Pokémon at the top of the catalogue.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
struct CatalogueCover: View {
    let pokemon: Pokemon
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout())

        layout {
            VStack(alignment: .leading, spacing: 10) {
                if let number = pokemon.number {
                    Text(String(format: "Nº %03d", number))
                        .font(.caption.monospaced().weight(.bold))
                        .foregroundStyle(Color(red: 0.79, green: 0.91, blue: 0.62))
                }
                Text(pokemon.displayName)
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                Label("View entry", systemImage: "arrow.up.right")
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)

            PokemonArtwork(pokemon: pokemon)
                .frame(maxWidth: .infinity)
                .frame(height: 132)
                .accessibilityHidden(true)
        }
        .padding(20)
        .background {
            ZStack {
                Color(red: 0.09, green: 0.24, blue: 0.20)
                ContourLines().foregroundStyle(.white.opacity(0.19))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

struct PokemonCard: View {
    let pokemon: Pokemon

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                SpecimenPlate(number: pokemon.number)
                PokemonArtwork(pokemon: pokemon)
                    .padding(.top, 15)
                    .padding(.bottom, 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityHidden(true)
                if let number = pokemon.number {
                    Text(String(format: "#%03d", number))
                        .font(.caption.monospaced().weight(.semibold))
                        .padding(9)
                }
            }
            .frame(height: 120)

            HStack(alignment: .firstTextBaseline) {
                Text(pokemon.displayName)
                    .font(.system(.headline, design: .serif))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 2)
                Image(systemName: "arrow.up.right")
                    .font(.caption2.weight(.bold))
                    .accessibilityHidden(true)
            }
            .padding(12)
        }
        .foregroundStyle(Color("GuideInk"))
        .background(Color("GuidePanel"))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color("GuideInk").opacity(0.13)) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pokemon.displayName)
        .accessibilityValue(pokemon.number.map { "Number \($0)" } ?? "")
    }
}

struct SpecimenPlate: View {
    let number: Int?
    private static let colors = ["GuideSage", "GuideOchre", "GuideClay"]

    var body: some View {
        ZStack {
            Color(Self.colors[(number ?? 0) % Self.colors.count])
            ContourLines().foregroundStyle(Color("GuideInk").opacity(0.15))
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

struct ContourLines: View {
    private static let rings = Path { path in
        for ring in 1...12 {
            let radius = CGFloat(ring) / 10
            for step in 0..<80 {
                let angle = CGFloat(step) * .pi / 40
                let relief = 1 + 0.08 * sin(3 * angle) + 0.06 * cos(5 * angle)
                let point = CGPoint(x: radius * relief * cos(angle) * 1.32,
                                    y: radius * relief * sin(angle))
                if step == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            path.closeSubpath()
        }
    }

    var body: some View {
        Canvas { context, size in
            let scale = max(size.height, 1)
            context.translateBy(x: size.width * 0.78, y: size.height * 0.5)
            context.scaleBy(x: scale, y: scale)
            context.stroke(Self.rings, with: .foreground, lineWidth: 0.7 / scale)
        }
        .accessibilityHidden(true)
    }
}

/// Loads catalogue artwork for a Pokémon and displays a placeholder when needed.
struct PokemonArtwork: View {
    let pokemon: Pokemon
    var animatesLanding = false

    private var artworkURL: URL? {
        guard let number = pokemon.number else { return nil }
        return URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/\(number).png")
    }

    var body: some View {
        AsyncImage(url: artworkURL) { phase in
            switch phase {
            case .success(let image):
                let artwork = image.resizable().scaledToFit()
                if animatesLanding {
                    artwork.modifier(ArtworkLanding())
                } else {
                    artwork
                }
            case .empty where artworkURL != nil:
                ProgressView()
            default:
                Image(systemName: "photo")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct ArtworkLanding: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pose = Pose.arrival

    private struct Pose: Equatable {
        var offset: CGFloat = 0
        var width: CGFloat = 1
        var height: CGFloat = 1
        var opacity: Double = 1

        static let arrival = Pose(offset: -48, width: 0.97, height: 1.03, opacity: 0.25)
        static let touchdown = Pose(width: 0.98, height: 1.02)
        static let impact = Pose(width: 1.08, height: 0.92)
        static let rebound = Pose(offset: -6, width: 0.99, height: 1.01)
        static let resting = Pose()
    }

    func body(content: Content) -> some View {
        let visiblePose = reduceMotion ? .resting : pose

        content
            .scaleEffect(x: visiblePose.width, y: visiblePose.height, anchor: .bottom)
            .offset(y: visiblePose.offset)
            .opacity(visiblePose.opacity)
            .task(id: reduceMotion) { await land() }
    }

    @MainActor private func land() async {
        guard pose == .arrival else { return }
        guard !reduceMotion else {
            pose = .resting
            return
        }

        do {
            try await Task.sleep(for: .milliseconds(35))
            withAnimation(.easeIn(duration: 0.16)) { pose = .touchdown }
            try await Task.sleep(for: .milliseconds(160))
            withAnimation(.easeOut(duration: 0.055)) { pose = .impact }
            try await Task.sleep(for: .milliseconds(55))
            withAnimation(.easeOut(duration: 0.10)) { pose = .rebound }
            try await Task.sleep(for: .milliseconds(100))
            withAnimation(.easeInOut(duration: 0.10)) { pose = .resting }
        } catch {
            pose = .resting
        }
    }
}
