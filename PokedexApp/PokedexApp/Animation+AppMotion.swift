//
//  Animation+AppMotion.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 12/12/26.
//

import SwiftUI

extension Animation {
    static let catalogueCompassEntrance = spring(response: 0.48, dampingFraction: 0.64)
    static let catalogueSplashExit = easeOut(duration: 0.3)
}

extension AnyTransition {
    static func catalogueSplash(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .identity : .opacity
    }
}

extension TimelineSchedule where Self == AnimationTimelineSchedule {
    static var retroSpriteFrames: Self { .animation(minimumInterval: 1.0 / 30.0) }
}

enum CatalogueSplashTiming {
    static let visibleDuration = Duration.milliseconds(1_050)
}

extension View {
    func pokemonArtworkLanding() -> some View {
        modifier(ArtworkLanding())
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
