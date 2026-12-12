//
//  PokemonCryPlayer.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 12/2/26.
//

import SwiftUI
import WebKit

/// Adds tap-to-play cry audio to the artwork on supported iOS versions.
///
/// - Author: Stefan Bayne
/// - Since: 2026-12-02
struct PokemonCryArtwork<Artwork: View>: View {
    let url: URL?
    let pokemonName: String
    @ViewBuilder let artwork: Artwork

    @State private var playbackID: UUID?
    @State private var didFail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            artwork
                .overlay(alignment: .bottomTrailing) {
                    if url != nil {
                        Button {
                            didFail = false
                            playbackID = playbackID == nil ? UUID() : nil
                        } label: {
                            Image(systemName: playbackID == nil ? "speaker.wave.2" : "stop.fill")
                                .font(.body.weight(.semibold))
                                .frame(width: 44, height: 44)
                                .background(.regularMaterial, in: Circle())
                                .padding(12)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(playbackID == nil ? "Play \(pokemonName)’s cry" : "Stop cry")
                        .accessibilityIdentifier("pokemon-cry")
                    }
                }

            if url != nil && didFail {
                Text("The cry couldn’t play. Tap the artwork to try again.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("pokemon-cry-error")
            }
        }
        .overlay(alignment: .bottomLeading) {
            if let url, let playbackID {
                CryAudioView(url: url) { failed in
                    guard self.playbackID == playbackID else { return }
                    self.playbackID = nil
                    didFail = failed
                }
                .id(playbackID)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .onChange(of: url) { _ in
            playbackID = nil
            didFail = false
        }
        .onDisappear { playbackID = nil }
    }
}

private struct CryAudioView: UIViewRepresentable {
    let url: URL
    let didFinish: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(didFinish: didFinish)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.userContentController.add(context.coordinator, name: "cryPlayback")

        let view = WKWebView(frame: .zero, configuration: configuration)
        // WebKit decodes the Ogg audio returned by PokéAPI.
        let encodedURL = Data(url.absoluteString.utf8).base64EncodedString()
        view.loadHTMLString("""
            <audio id="cry"></audio>
            <script>
            const audio = document.getElementById("cry");
            const notify = failed => window.webkit.messageHandlers.cryPlayback.postMessage(failed);
            audio.onended = () => notify(false);
            audio.onerror = () => notify(true);
            audio.src = atob("\(encodedURL)");
            audio.play().catch(() => notify(true));
            </script>
            """, baseURL: nil)
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "cryPlayback")
        uiView.stopLoading()
        uiView.evaluateJavaScript("document.getElementById('cry')?.pause()")
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let didFinish: (Bool) -> Void

        init(didFinish: @escaping (Bool) -> Void) {
            self.didFinish = didFinish
        }

        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard let failed = message.body as? Bool else { return }
            didFinish(failed)
        }
    }
}
