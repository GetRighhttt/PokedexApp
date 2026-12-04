# Pokédex

An illustrated Pokémon field guide for iOS, built with SwiftUI. Browse 550 bundled entries, search by name or Pokédex number, and open an entry to see its types, stats, moves, and evolution family. Bookmark favorites to keep them in the Saved tab.

## Revisiting the app

I built this project to learn SwiftUI. The [original welcome screen](docs/screenshots/before.png) gave me a place to try animation and navigation. When I came back to the app, I wanted it to work as a quick reference, so I made the searchable catalogue the first screen.

| Before the redesign | After the redesign |
| :---: | :---: |
| <img src="docs/screenshots/catalogue-before.png" width="280" alt="Previous searchable catalogue with mint cards"> | <img src="docs/screenshots/catalogue.png" width="280" alt="Field guide catalogue with a featured Sandile entry and topographic cards"> |

Once the browsing flow was in place, I gave the catalogue the look of an illustrated field guide. I used a paper palette, contour lines, and a featured entry at the top. Search stays within reach as you browse.

While adding numbers to the cards, I found that the first entry in the bundled list is Sandile, #551. The app used its position in the list and requested artwork and details for Pokémon #001. I switched those lookups to use the ID from each entry's PokéAPI URL.

## Evolution families

Open **Evolution** from a Pokémon’s detail page to see the whole family tree. The connections show the level, item, or other condition for each evolution. The chart below compares HP, Attack, Defense, and Speed on one scale.

| Sandile’s evolution line | Applin’s branching evolutions |
| :---: | :---: |
| <img src="docs/screenshots/evolution-sandile.png" width="280" alt="Sandile, Krokorok, and Krookodile with level requirements and comparable stats"> | <img src="docs/screenshots/evolution-applin.png" width="280" alt="Applin branches into Flapple, Appletun, or Dipplin based on the item used"> |

Tap a Pokémon in the tree to change the artwork and highlight its stats. Tap the selected Pokémon’s artwork or name to open its detail page when it’s a different entry. If you’ve tapped **Play sprite**, switching stages plays the newly selected Pokémon’s sprite when available. [Krokorok sprite preview](docs/screenshots/evolution-sprite.png)

## Moves and cries

Tap a move in the **Moves** list to see its type, category, power, accuracy, PP, and description in a sheet. On iOS 18.4 or later, tap a Pokémon’s artwork on its detail page to play its cry when one is available.

<img src="docs/screenshots/move-bite.png" width="280" alt="Bite’s move details, including power, accuracy, and PP">

## Where to catch

Open **Where to catch** from a Pokémon’s detail page and pick a game version. The location cards show recorded encounter methods, levels, conditions, and rates where available. The game picker lists versions that have encounter data in PokéAPI.

<img src="docs/screenshots/encounters-sandile.png" width="280" alt="Recorded locations for Sandile in Pokémon Black">

## Run locally

Open `PokedexApp/PokedexApp.xcodeproj` in Xcode and run the `PokedexApp` scheme on an iPhone or iPad simulator running iOS 16.1 or later. The bundled list starts at Sandile (#551) and also contains alternate forms; it is not a complete National Pokédex. The app fetches artwork and details from PokéAPI over the network. No API key is needed. Saved Pokémon IDs are stored locally in UserDefaults.

## Architecture

The SwiftUI screens share an observable `ViewModel` for catalogue search, bookmarks, and detail requests. `PokemonManager` reads the bundled JSON and fetches details, moves, encounters, and evolution families. Models decode the API responses and group encounter records by game.

## Original demos

- [Demo 1](https://user-images.githubusercontent.com/105057858/203657856-8a356e44-cd3c-4654-86ee-ae23636383d0.MOV)
- [Demo 2](https://user-images.githubusercontent.com/105057858/203658153-6e527991-d7ea-4f18-8be9-d15e3592f0d1.MOV)
