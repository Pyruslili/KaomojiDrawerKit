# KaomojiDrawerKit

A small SwiftUI kaomoji drawer for chat composers. Browse by category, insert a face into your draft, and let people add or remove their own collection without leaving the app.

`(づ￣ ³￣)づ～`

## Features

- Horizontal category tabs for quick browsing
- Tap to insert without sending
- Add and delete kaomoji
- Local persistence with `UserDefaults`
- Customizable colors and gradient background
- Original vector icons included
- 21 bundled categories with 204 starter kaomoji
- iOS 17+ and macOS 14+ (including Mac Catalyst)
- No third-party dependencies

## Installation

In Xcode, choose **File → Add Package Dependencies…** and enter:

```text
https://github.com/Pyruslili/KaomojiDrawerKit
```

Or add it to `Package.swift`:

```swift
.package(url: "https://github.com/Pyruslili/KaomojiDrawerKit.git", from: "1.0.0")
```

## Usage

```swift
import KaomojiDrawerKit
import SwiftUI

struct Composer: View {
    @State private var draft = ""
    @State private var showDrawer = false
    @StateObject private var kaomoji = KaomojiLibraryStore()

    var body: some View {
        HStack {
            Button {
                showDrawer = true
            } label: {
                Image(systemName: "face.smiling")
            }

            TextField("Message", text: $draft)
        }
        .sheet(isPresented: $showDrawer) {
            KaomojiDrawer(store: kaomoji) { face in
                draft += face
            }
            .presentationDetents([.medium, .large])
        }
    }
}
```

Selecting a kaomoji only returns its string through `onSelect`. Sending remains under your app's control.

## Custom style

```swift
let ink = KaomojiDrawerStyle(
    backgroundTop: Color(red: 0.08, green: 0.08, blue: 0.10),
    backgroundBottom: Color(red: 0.12, green: 0.09, blue: 0.13),
    glow: .purple,
    card: Color.white.opacity(0.08),
    accent: .pink,
    text: .white,
    secondaryText: Color.white.opacity(0.62)
)

KaomojiDrawer(store: kaomoji, style: ink) { face in
    draft += face
}
```

## Bring your own library

Create the store with your own categories:

```swift
let store = KaomojiLibraryStore(categories: [
    KaomojiCategory(name: "Cats", items: [
        "ᓚᘏᗢ",
        "^⌯𖥦⌯^ ੭",
        "ฅ՞••՞ฅ"
    ])
])
```

The bundled JSON is intentionally a starter library. Apps can replace it with their own curated set.

## Why a drawer instead of a custom keyboard?

Apps cannot modify Apple's built-in kaomoji list. A keyboard extension is possible, but it brings a separate target, permissions, and system-wide input behavior. An in-app drawer is lighter and keeps insertion close to the chat composer.

## License

MITNC-1.0. The three included SVG icons are original project artwork and are covered by the same license.
