import Combine
import SwiftUI

public struct KaomojiCategory: Codable, Identifiable, Equatable, Sendable {
    public var name: String
    public var items: [String]

    public var id: String { name }

    public init(name: String, items: [String]) {
        self.name = name
        self.items = items
    }
}

@MainActor
public final class KaomojiLibraryStore: ObservableObject {
    @Published public private(set) var categories: [KaomojiCategory]

    private let storageKey: String
    private let defaults: UserDefaults

    public init(
        categories: [KaomojiCategory]? = nil,
        storageKey: String = "KaomojiDrawerKit.library.v1",
        defaults: UserDefaults = .standard
    ) {
        self.storageKey = storageKey
        self.defaults = defaults

        if let categories {
            self.categories = categories
        } else if let data = defaults.data(forKey: storageKey),
                  let saved = try? JSONDecoder().decode([KaomojiCategory].self, from: data),
                  !saved.isEmpty {
            self.categories = saved
        } else {
            self.categories = Self.bundledCategories()
        }
    }

    public func add(_ rawValue: String, to categoryName: String = "My Kaomoji") {
        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }

        let target = categoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName = target.isEmpty ? "My Kaomoji" : target

        if let index = categories.firstIndex(where: { $0.name == resolvedName }) {
            guard !categories[index].items.contains(value) else { return }
            categories[index].items.insert(value, at: 0)
        } else {
            categories.insert(KaomojiCategory(name: resolvedName, items: [value]), at: 0)
        }
        persist()
    }

    public func delete(_ value: String, from categoryName: String) {
        guard let index = categories.firstIndex(where: { $0.name == categoryName }) else { return }
        categories[index].items.removeAll { $0 == value }
        if categories[index].items.isEmpty {
            categories.remove(at: index)
        }
        persist()
    }

    public func resetToBundledLibrary() {
        categories = Self.bundledCategories()
        persist()
    }

    public static func bundledCategories() -> [KaomojiCategory] {
        guard let url = Bundle.module.url(forResource: "DefaultKaomoji", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([KaomojiCategory].self, from: data) else {
            return [KaomojiCategory(name: "Cute", items: ["(˶ᵔ ᵕ ᵔ˶)", "(づ￣ ³￣)づ～"])]
        }
        return decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(categories) else { return }
        defaults.set(data, forKey: storageKey)
    }
}

public struct KaomojiDrawerStyle {
    public var backgroundTop: Color
    public var backgroundBottom: Color
    public var glow: Color
    public var card: Color
    public var accent: Color
    public var text: Color
    public var secondaryText: Color
    public var onAccent: Color

    public init(
        backgroundTop: Color,
        backgroundBottom: Color,
        glow: Color,
        card: Color,
        accent: Color,
        text: Color,
        secondaryText: Color,
        onAccent: Color = .white
    ) {
        self.backgroundTop = backgroundTop
        self.backgroundBottom = backgroundBottom
        self.glow = glow
        self.card = card
        self.accent = accent
        self.text = text
        self.secondaryText = secondaryText
        self.onAccent = onAccent
    }

    public static let rose = KaomojiDrawerStyle(
        backgroundTop: Color(red: 0.984, green: 0.933, blue: 0.941),
        backgroundBottom: Color(red: 0.965, green: 0.902, blue: 0.910),
        glow: Color(red: 0.847, green: 0.588, blue: 0.659),
        card: Color.white.opacity(0.72),
        accent: Color(red: 0.76, green: 0.37, blue: 0.49),
        text: Color(red: 0.23, green: 0.18, blue: 0.20),
        secondaryText: Color(red: 0.46, green: 0.38, blue: 0.41)
    )
}

public struct KaomojiDrawer: View {
    @ObservedObject private var store: KaomojiLibraryStore
    private let style: KaomojiDrawerStyle
    private let title: String
    private let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var activeCategory: String?
    @State private var addCategory = "My Kaomoji"
    @State private var newKaomoji = ""
    @State private var isEditing = false

    private let columns = [GridItem(.adaptive(minimum: 132), spacing: 8)]

    public init(
        store: KaomojiLibraryStore,
        title: String = "Kaomoji Drawer",
        style: KaomojiDrawerStyle = .rose,
        onSelect: @escaping (String) -> Void
    ) {
        self.store = store
        self.title = title
        self.style = style
        self.onSelect = onSelect
    }

    private var visibleCategories: [KaomojiCategory] {
        guard let activeCategory else { return store.categories }
        return store.categories.filter { $0.name == activeCategory }
    }

    public var body: some View {
        VStack(spacing: 0) {
            header
            categoryTabs

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20, pinnedViews: [.sectionHeaders]) {
                    ForEach(visibleCategories) { category in
                        categorySection(category)
                    }
                    addPanel
                        .padding(.top, 6)
                        .padding(.bottom, 18)
                }
                .padding(.top, 8)
            }
            .id(activeCategory ?? "__all__")
        }
        .background(drawerBackground.ignoresSafeArea())
        .onChange(of: store.categories) { _, categories in
            if let activeCategory,
               !categories.contains(where: { $0.name == activeCategory }) {
                self.activeCategory = nil
            }
        }
    }

    private var drawerBackground: some View {
        ZStack {
            LinearGradient(
                colors: [style.backgroundTop, style.backgroundBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [style.glow.opacity(0.22), .clear],
                center: UnitPoint(x: 0.85, y: 0.04),
                startRadius: 0,
                endRadius: 320
            )
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            iconButton(
                image: "KaomojiTidy",
                label: isEditing ? "Finish editing" : "Edit kaomoji",
                active: isEditing
            ) {
                withAnimation(.easeOut(duration: 0.16)) { isEditing.toggle() }
            }

            Spacer()

            VStack(spacing: 1) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.text)
                Text("\(store.categories.reduce(0) { $0 + $1.items.count }) faces")
                    .font(.system(size: 10, weight: .regular, design: .rounded))
                    .foregroundStyle(style.secondaryText)
            }

            Spacer()

            iconButton(image: "KaomojiClose", label: "Close drawer", active: false) {
                dismiss()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    private var categoryTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                categoryTab(title: "All", category: nil)
                ForEach(store.categories) { category in
                    categoryTab(title: category.name, category: category.name)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
        .padding(.bottom, 2)
    }

    private func categoryTab(title: String, category: String?) -> some View {
        let selected = activeCategory == category
        return Button {
            withAnimation(.easeOut(duration: 0.14)) { activeCategory = category }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: selected ? .semibold : .medium, design: .rounded))
                .foregroundStyle(selected ? style.onAccent : style.secondaryText)
                .padding(.horizontal, 13)
                .frame(height: 32)
                .background(Capsule().fill(selected ? style.accent : style.card))
                .overlay(Capsule().strokeBorder(style.accent.opacity(selected ? 0 : 0.12), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func iconButton(
        image: String,
        label: String,
        active: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(image, bundle: .module)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
                .foregroundStyle(style.accent)
                .frame(width: 46, height: 46)
                .background(Circle().fill(active ? style.accent.opacity(0.16) : style.card))
                .overlay(Circle().strokeBorder(style.accent.opacity(active ? 0.24 : 0.12), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func categorySection(_ category: KaomojiCategory) -> some View {
        Section {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                ForEach(category.items, id: \.self) { kaomoji in
                    KaomojiCell(
                        kaomoji: kaomoji,
                        isEditing: isEditing,
                        style: style,
                        onSelect: {
                            onSelect(kaomoji)
                            dismiss()
                        },
                        onDelete: {
                            withAnimation(.easeOut(duration: 0.14)) {
                                store.delete(kaomoji, from: category.name)
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, 16)
        } header: {
            HStack {
                Text(category.name)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.text)
                Spacer()
                Text("\(category.items.count)")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(style.secondaryText)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(style.backgroundTop.opacity(0.94))
        }
    }

    private var addPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Add a new face")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.text)
                Spacer()
                Menu {
                    Button("My Kaomoji") { addCategory = "My Kaomoji" }
                    ForEach(store.categories.filter { $0.name != "My Kaomoji" }) { category in
                        Button(category.name) { addCategory = category.name }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(addCategory)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(style.accent)
                }
            }

            HStack(spacing: 8) {
                TextField("Paste or type a kaomoji", text: $newKaomoji)
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(style.text)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(RoundedRectangle(cornerRadius: 12).fill(style.card))

                Button {
                    store.add(newKaomoji, to: addCategory)
                    newKaomoji = ""
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(style.onAccent)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(style.accent))
                }
                .buttonStyle(.plain)
                .disabled(newKaomoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(newKaomoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(style.card))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(style.accent.opacity(0.12), lineWidth: 1))
        .padding(.horizontal, 16)
    }
}

private struct KaomojiCell: View {
    let kaomoji: String
    let isEditing: Bool
    let style: KaomojiDrawerStyle
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(action: onSelect) {
                Text(kaomoji)
                    .font(.system(size: 14))
                    .foregroundStyle(style.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
                    .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
                    .padding(.leading, 11)
                    .padding(.trailing, isEditing ? 32 : 11)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(style.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(style.accent.opacity(0.10), lineWidth: 0.8)
                            )
                    )
            }
            .buttonStyle(.plain)
            .disabled(isEditing)

            if isEditing {
                Button(action: onDelete) {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.red.opacity(0.78))
                        .frame(width: 32, height: 42)
                }
                .buttonStyle(.plain)
            }
        }
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
