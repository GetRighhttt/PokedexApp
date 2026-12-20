//
//  Splash.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import SwiftUI

/// Runs the launch animation before opening the catalogue and respects Reduce Motion.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
struct Splash: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingSplash = true
    @State private var needleAngle = -40.0

    var body: some View {
        ZStack {
            ContentView()
                .accessibilityHidden(isShowingSplash)
                .allowsHitTesting(!isShowingSplash)

            if isShowingSplash {
                launchScreen
                    .transition(.catalogueSplash(reduceMotion: reduceMotion))
                    .zIndex(1)
                    .task { await playSplash() }
            }
        }
    }

    private var launchScreen: some View {
        ZStack {
            Color("GuidePaper").ignoresSafeArea()
            ContourLines()
                .foregroundStyle(Color("GuideInk").opacity(0.13))
                .ignoresSafeArea()

            VStack(spacing: 20) {
                compass
                    .accessibilityHidden(true)

                Text("Pokédex")
                    .font(.system(.largeTitle, design: .serif, weight: .black))
                    .foregroundStyle(Color("GuideInk"))
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(24)
        }
    }

    private var compass: some View {
        let forest = Color(red: 0.09, green: 0.24, blue: 0.20)
        let ivory = Color(red: 0.96, green: 0.95, blue: 0.91)
        let gold = Color(red: 0.96, green: 0.87, blue: 0.68)

        return ZStack {
            Image(systemName: "scope")
                .font(.system(size: 68, weight: .medium))
                .foregroundStyle(ivory)

            ZStack {
                Circle().fill(forest).frame(width: 40, height: 40)
                Canvas { context, size in
                    let midpoint = size.height / 2
                    let left = CGPoint(x: 0, y: midpoint)
                    let right = CGPoint(x: size.width, y: midpoint)
                    let north = CGPoint(x: size.width / 2, y: 0)
                    let south = CGPoint(x: size.width / 2, y: size.height)
                    context.fill(Path { path in
                        path.addLines([left, north, right])
                        path.closeSubpath()
                    }, with: .color(gold))
                    context.fill(Path { path in
                        path.addLines([right, south, left])
                        path.closeSubpath()
                    }, with: .color(ivory))
                }
                .frame(width: 13, height: 38)
                Circle().fill(forest).frame(width: 4, height: 4)
            }
            .rotationEffect(.degrees(45 + (reduceMotion ? 0 : needleAngle)))
        }
        .frame(width: 112, height: 112)
        .background(forest, in: RoundedRectangle(cornerRadius: 26))
    }

    @MainActor
    private func playSplash() async {
        if !reduceMotion {
            withAnimation(.catalogueCompassEntrance) {
                needleAngle = 0
            }
        }

        do {
            try await Task.sleep(for: CatalogueSplashTiming.visibleDuration)
        } catch {
            return
        }

        withAnimation(reduceMotion ? nil : .catalogueSplashExit) {
            isShowingSplash = false
        }
    }
}

struct Splash_Previews: PreviewProvider {
    static var previews: some View {
        Splash()
    }
}
