import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ViewModel()
    @FocusState private var isSearchFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 280 : 146), spacing: 12, alignment: .top)]
    }

    var body: some View {
        TabView {
            catalogue
                .tabItem { Label("Catalogue", systemImage: "square.grid.2x2") }

            NavigationStack {
                SavedPokemonView()
                    .navigationDestination(for: Pokemon.self, destination: pokemonDetail)
            }
            .tabItem { Label("Saved", systemImage: "bookmark") }
        }
        .tint(Color("GuideInk"))
        .environmentObject(viewModel)
    }

    private var catalogue: some View {
        let entries = viewModel.filteredPokemon
        let cover = viewModel.searchText.isEmpty ? entries.first : nil
        let cards = entries.dropFirst(cover == nil ? 0 : 1)

        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let cover {
                        NavigationLink(value: cover) {
                            CatalogueCover(pokemon: cover)
                        }
                        .buttonStyle(.plain)
                    }

                    HStack {
                        Text(viewModel.searchText.isEmpty ? "Species index" : "Search results")
                            .font(.system(.title3, design: .serif, weight: .bold))
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Text("\(entries.count) entries")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if entries.isEmpty {
                        Label("No matching Pokémon", systemImage: "magnifyingglass")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 44)
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(cards) { pokemon in
                                NavigationLink(value: pokemon) {
                                    PokemonCard(pokemon: pokemon)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxWidth: 760)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color("GuidePaper"))
            .safeAreaInset(edge: .top, spacing: 0) {
                catalogueHeader
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Pokemon.self, destination: pokemonDetail)
        }
    }

    private func pokemonDetail(_ pokemon: Pokemon) -> some View {
        PokemonDetailView(pokemon: pokemon)
            .navigationTitle(pokemon.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
    }

    private var catalogueHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "scope")
                    .font(.title2.weight(.bold))
                    .accessibilityHidden(true)
                Text("Pokédex")
                    .font(.system(.largeTitle, design: .serif, weight: .black))
                Spacer()
            }
            .foregroundStyle(Color("GuideInk"))
            .accessibilityAddTraits(.isHeader)

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField("Search by name or number", text: $viewModel.searchText)
                    .focused($isSearchFocused)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { isSearchFocused = false }
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, viewModel.searchText.isEmpty ? 12 : 0)
            .frame(minHeight: 46)
            .background(Color("GuidePanel"), in: Capsule())
            .overlay { Capsule().strokeBorder(Color("GuideInk").opacity(0.24)) }
        }
        .frame(maxWidth: 760, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background(Color("GuidePaper"))
        .overlay(alignment: .bottom) { Divider() }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
