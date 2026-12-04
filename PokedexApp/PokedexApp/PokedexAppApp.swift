//
//  PokedexAppApp.swift
//  PokedexApp
//
//  Created by Stefan Bayne on 11/23/22.
//

import SwiftUI

/// Starts the field guide with its launch screen.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-23
@main
struct PokedexAppApp: App {
    var body: some Scene {
        WindowGroup {
            Splash()
        }
    }
}
