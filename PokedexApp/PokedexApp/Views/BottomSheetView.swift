//
//  BottomSheetView.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import ImageIO
import SwiftUI

/// Shows the selected Pokémon's artwork with an option to preview its retro sprite.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
struct BottomSheetView: View {
    let pokemon: Pokemon
    @State private var showsRetroSprite = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(pokemon.displayName)
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)

                Picker("Preview style", selection: $showsRetroSprite) {
                    Text("Artwork").tag(false)
                    Text("Retro sprite").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 320)

                if showsRetroSprite {
                    SpritePreview(pokemon: pokemon)
                } else {
                    HomeArtwork(pokemon: pokemon)
                        .frame(width: 140, height: 140)
                        .background(.thinMaterial, in: Circle())
                        .accessibilityHidden(true)
                }

                if let url = URL(string: pokemon.url) {
                    Link(destination: url) {
                        Label("View PokéAPI data", systemImage: "arrow.up.right")
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .foregroundStyle(Color("GuideInk"))
        .background(Color("GuidePaper").ignoresSafeArea())
    }

}

struct HomeArtwork: View {
    let pokemon: Pokemon

    var body: some View {
        let url = pokemon.number.flatMap {
            URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/home/\($0).png")
        }

        return AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFit()
            case .empty where url != nil:
                ProgressView()
            default:
                PokemonArtwork(pokemon: pokemon)
            }
        }
    }
}

/// Plays frames using the source image's timing and can fall back to the main artwork.
struct SpritePreview: View {
    let pokemon: Pokemon
    var showsArtworkFallback = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animation: AnimatedSprite?
    @State private var animationStart = Date()
    @State private var didFinishLoading = false

    private var stillURL: URL? {
        pokemon.number.flatMap {
            URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/\($0).png")
        }
    }

    private var animationURL: URL? {
        guard !reduceMotion, let number = pokemon.number else { return nil }
        return URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/showdown/\(number).gif")
    }

    var body: some View {
        VStack(spacing: 8) {
            sprite
                .frame(width: 140, height: 140)
                .background(.thinMaterial, in: Circle())
                .accessibilityHidden(true)

            Text(playbackStatus)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .task(id: animationURL) { await loadAnimation() }
    }

    private var playbackStatus: String {
        if reduceMotion { return "Still sprite · Reduce Motion is on" }
        if animation != nil { return "Animated sprite" }
        if didFinishLoading || animationURL == nil { return "Still sprite · Animation unavailable" }
        return "Loading animation…"
    }

    private var sprite: some View {
        Group {
            if let animation, !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    Image(decorative: animation.frame(at: context.date.timeIntervalSince(animationStart)), scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                }
            } else if showsArtworkFallback {
                HomeArtwork(pokemon: pokemon)
            } else {
                AsyncImage(url: stillURL) { phase in
                    switch phase {
                    case .success(let sprite):
                        sprite.resizable().interpolation(.none).scaledToFit()
                    case .empty where stillURL != nil:
                        ProgressView()
                    default:
                        PokemonArtwork(pokemon: pokemon)
                    }
                }
            }
        }
    }

    @MainActor
    private func loadAnimation() async {
        guard let animationURL, animation == nil else { return }
        didFinishLoading = false
        defer {
            if !Task.isCancelled { didFinishLoading = true }
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: animationURL)
            guard let response = response as? HTTPURLResponse,
                  (200..<300).contains(response.statusCode),
                  !Task.isCancelled,
                  let sprite = AnimatedSprite(data: data) else { return }
            animationStart = Date()
            animation = sprite
        } catch {
            // Keep the still sprite if the GIF request fails.
        }
    }
}

private struct AnimatedSprite {
    private let frames: [CGImage]
    private let frameEnds: [TimeInterval]
    private let duration: TimeInterval

    init?(data: Data) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 1 else { return nil }

        var images: [CGImage] = []
        var endTimes: [TimeInterval] = []
        var elapsed: TimeInterval = 0
        for index in 0..<count {
            guard let image = CGImageSourceCreateImageAtIndex(source, index, nil),
                  let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any],
                  let gif = properties[kCGImagePropertyGIFDictionary as String] as? [String: Any]
            else { return nil }

            let delay = gif[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double
                ?? gif[kCGImagePropertyGIFDelayTime as String] as? Double
                ?? 0.1
            elapsed += delay >= 0.02 && delay.isFinite ? delay : 0.1
            images.append(image)
            endTimes.append(elapsed)
        }
        frames = images
        frameEnds = endTimes
        duration = elapsed
    }

    func frame(at elapsed: TimeInterval) -> CGImage {
        let position = max(0, elapsed).truncatingRemainder(dividingBy: duration)
        let index = frameEnds.firstIndex { position < $0 } ?? 0
        return frames[index]
    }
}

struct BottomSheetView_Previews: PreviewProvider {
    static var previews: some View {
        BottomSheetView(pokemon: Pokemon.samplePokemon)
    }
}
