import SwiftUI

struct PokemonMovesView: View {
    let pokemonName: String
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
                        Text(move.displayName)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color("GuidePaper"))
        .navigationTitle("Moves")
        .navigationBarTitleDisplayMode(.inline)
    }
}
