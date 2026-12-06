# Pokédex for iOS

![Pokédex field guide lettering beside a magnifying glass and a terrain map](docs/readme-header.jpg)

An illustrated Pokémon field guide built with SwiftUI. Search by name or Pokédex number, explore evolution families, compare stats, and bookmark favorites.

I built this app to learn SwiftUI and later returned to turn it into a searchable reference. The current catalogue uses a paper palette, contour lines, and a featured entry at the top.

## Screenshots and demos

| Catalogue | Evolution family | Move details |
| :---: | :---: | :---: |
| <img src="docs/screenshots/catalogue.png" width="250" alt="Field guide catalogue with a featured Sandile and searchable Pokémon cards"> | <img src="docs/screenshots/evolution-applin.png" width="250" alt="Applin's branching evolution tree with Dipplin selected"> | <img src="docs/screenshots/move-bite.png" width="250" alt="Bite move sheet with power, accuracy, and PP"> |

### Evolution and encounters

| Evolution comparison | Encounters |
| :---: | :---: |
| <img src="docs/screenshots/evolution-sandile.png" width="250" alt="Sandile’s evolution family with its stages and stat comparison"> | <img src="docs/screenshots/encounters-sandile.png" width="250" alt="Sandile’s encounter locations in Pokémon Black"> |

See [sprite playback](docs/screenshots/evolution-sprite.png) for an evolution stage.

The [original welcome screen](docs/screenshots/before.png), [previous catalogue](docs/screenshots/catalogue-before.png), and original demos ([1](https://user-images.githubusercontent.com/105057858/203657856-8a356e44-cd3c-4654-86ee-ae23636383d0.MOV), [2](https://user-images.githubusercontent.com/105057858/203658153-6e527991-d7ea-4f18-8be9-d15e3592f0d1.MOV)) document the earlier learning version.

## Features

- Browse 550 bundled entries, search by name or number, and keep bookmarks in the Saved tab.
- View types, base stats, and moves. Open a move sheet for its category, power, accuracy, PP, and description.
- Explore linear and branching evolution families with level, item, and other conditions. Select stages to compare HP, Attack, Defense, and Speed on a shared scale.
- Play a selected stage's sprite when available and open its detail page from the evolution view.
- Choose a game version to see recorded encounter locations, methods, levels, conditions, and rates where PokéAPI supplies them.
- Tap detail artwork to play a Pokémon's cry when available on iOS 18.4 or later.

The bundled catalogue covers a subset of the National Pokédex, starting with Sandile (#551) and including alternate forms. Artwork and detail data load over the network.

## Architecture and technology

SwiftUI screens share an observable `ViewModel` for catalogue search, bookmarks, and detail requests. `PokemonManager` loads bundled JSON and fetches Pokémon, moves, encounters, and evolution data using URLSession, async/await, and Codable models. Bookmark IDs are stored locally in UserDefaults.

Evolution branches resolve concurrently with Swift task groups, then return to the API's display order. Pokémon identity comes from each entry's PokéAPI URL. This fixes an earlier bug where the first bundled entry, Sandile, requested #001 artwork and details because lookups used its list position.

| Location | Responsibility |
| --- | --- |
| `PokedexApp/PokedexApp/Views/` | Catalogue, details, evolution, moves, encounters, and saved screens |
| `PokedexApp/PokedexApp/ViewModels/` | Search, bookmarks, and detail request entry points |
| `PokedexApp/PokedexApp/Data/` | Bundled catalogue and API loading |
| `PokedexApp/PokedexApp/Model/` | API models and encounter grouping |

## Run locally

1. Clone `https://github.com/GetRighhttt/PokedexApp.git`.
2. Open `PokedexApp/PokedexApp.xcodeproj` in Xcode.
3. Select the `PokedexApp` scheme and an iPhone or iPad simulator running iOS 16.1 or later.
4. Run the app. Set your development team in Signing & Capabilities if using a physical device.

No API key is required. Internet access is needed for artwork, details, moves, evolution families, encounters, and audio. The bundled catalogue and bookmark IDs are local; saving an entry does not download its remote content.
