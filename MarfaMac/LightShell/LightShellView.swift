#if DEBUG
import SwiftUI

/// Frame FD2 Items of the Marfa app shell canvas, built to see how the light app's design feels in SwiftUI. Debug only;
/// only Items works, and nothing here writes.
struct LightShellView: View {
    static let windowID = "light-shell"
    /// Opens the window at launch and leaves the main window shut, so the prototype is all a run shows.
    static let flag = "-MarfaMacLightShell"
    static var isRequested: Bool { ProcessInfo.processInfo.arguments.contains(flag) }

    let libraries: Libraries

    var body: some View {
        VStack(spacing: 0) {
            if let library = libraries.current {
                LightShellPage(library: library)
            } else {
                LightShellBar(query: .constant(""))
                LightShellSheet { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
            }
        }
        .font(.system(size: 13))
        .foregroundStyle(LightShellInk.text)
        .environment(\.colorScheme, .light)
        .ignoresSafeArea(.container, edges: .top)
        // The window holds at 1040 by 700. SwiftUI adds the hidden title bar's 32 points, which the bar is drawn over,
        // to the content's minimum.
        .frame(minWidth: 1040, minHeight: 700 - 32)
        .containerBackground(LightShellInk.desk, for: .window)
        .background(LightShellWindowButtons(barHeight: 48))
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
    }
}

/// The frame's values (`shell.css`, `r2.css` and `fd.css` on the canvas), in the light theme the frame is drawn in.
enum LightShellInk {
    static let desk = Color(hex: 0xEBF0F6)
    static let sheet = Color(hex: 0xFCFCFB)
    static let text = Color(hex: 0x1B1B1A)
    static let text2 = Color(hex: 0x5C5B57)
    static let text3 = Color(hex: 0x6F6E69)
    static let hover = Color.black.opacity(0.035)
    static let selected = Color.black.opacity(0.07)
    static let fill = Color.black.opacity(0.055)
    static let shortcut = Color.black.opacity(0.32)
    static let accentText = Color(hex: 0x1650C4)
    static let feedFill = Color(hex: 0xE6EFFE)
    static let mark = Color(hex: 0x4FA3F7)

    /// The weight of titles, places, chips and day headings. The frame's CSS says 500, but its browser thins text
    /// (`-webkit-font-smoothing: antialiased`) and native text draws heavier, so regular is what matches the frame
    /// as seen. The Tuning panel switches to medium to compare.
    enum Weight: String, CaseIterable { case regular = "Regular, as the frame looks", medium = "Medium, as the frame's CSS says" }
    static let weightKnob = Knob.picker("Light shell", "Text weight", Weight.regular)
    static var emphasis: Font.Weight { Tuning.shared.choice(weightKnob, as: Weight.self) == .medium ? .medium : .regular }

    /// Frame FD3's one difference from FD2: each row's type icon sits on a tile of the type's colour, 13% over white.
    /// The Tuning panel switches it live; `-MarfaMacLightShellIcons tint` starts with it on.
    enum Icons: String, CaseIterable { case bare = "Bare", tint = "On a tint" }
    static let iconsKnob = Knob.picker("Light shell", "Type icons", Icons.bare)
    static let iconsFlag = "-MarfaMacLightShellIcons"
    static var iconsOnTint: Bool { Tuning.shared.choice(iconsKnob, as: Icons.self) == .tint }

    /// Applies the launch arguments that choose a knob, over what an earlier run kept.
    static func applyLaunchArguments(to tuning: Tuning) {
        let arguments = ProcessInfo.processInfo.arguments
        guard let at = arguments.firstIndex(of: iconsFlag), arguments.indices.contains(at + 1) else { return }
        tuning[iconsKnob] = .option(arguments[at + 1] == "tint" ? Icons.tint.rawValue : Icons.bare.rawValue)
    }

    static let sky = Color(hex: 0x1F6BF2)
    static let sea = Color(hex: 0x0E8478)
    static let leaf = Color(hex: 0x2A8F47)
    static let adobe = Color(hex: 0xD34A22)
    static let gold = Color(hex: 0xA87400)

    /// The colour the frame gives each kind it draws, by the icon Marfa's types carry for it.
    private static let drawn: [String: Color] = [
        "lucide:sticky-note": gold, "lucide:highlighter": gold, "lucide:rss": gold,
        "lucide:file": sky, "lucide:file-image": sky, "lucide:file-music": sky, "lucide:audio-lines": sky, "lucide:disc-3": sky,
        "lucide:scroll-text": sky, "lucide:layers": sky,
        "lucide:bookmark": adobe, "lucide:calendar": adobe, "lucide:ticket": adobe,
        "lucide:square-check-big": leaf,
        "lucide:message-square": sea, "lucide:messages-square": sea, "lucide:user": sea, "lucide:table": sea, "lucide:sheet": sea,
    ]

    /// The frame's colour for a kind it draws; for any other, the app's tone set on the nearest of the frame's five.
    static func type(_ icon: String?) -> Color {
        if let icon, let drawn = drawn[icon] { return drawn }
        return switch TypeTone(icon: icon) {
        case .blue, .indigo, .purple: sky
        case .teal: sea
        case .green: leaf
        case .red, .orange, .pink: adobe
        case .yellow: gold
        case .gray: text3
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// A hairline drawn outside a shape, as the frame's `box-shadow: 0 0 0 1px`.
private struct Hairline: ViewModifier {
    let radius: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content.background(RoundedRectangle(cornerRadius: radius + 1).fill(Color.black.opacity(opacity)).padding(-1))
    }
}

private extension View {
    func hairline(_ radius: CGFloat, _ opacity: Double = 0.07) -> some View { modifier(Hairline(radius: radius, opacity: opacity)) }
}

// MARK: - The page

private struct LightShellPage: View {
    let library: any ItemLibrary
    @State private var model = LightShellModel()
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            LightShellBar(query: $model.query)
            LightShellSheet {
                VStack(spacing: 0) {
                    LightShellChips(model: model)
                        .frame(maxWidth: 1080)
                        .padding(.horizontal, 12)
                    LightShellList(days: model.days, open: { openWindow(value: $0) })
                }
            }
        }
        .task(id: model.basis(of: library)) { model.refresh(from: library) }
    }
}

private struct LightShellSheet<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(LightShellInk.sheet, in: RoundedRectangle(cornerRadius: 12))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .hairline(12)
            .padding([.horizontal, .bottom], 8)
    }
}

// MARK: - The bar

struct LightShellBar: View {
    @Binding var query: String
    /// The window's own buttons sit here: three of 12 points, 8 apart, and 16 before Back.
    private let lights: CGFloat = 52 + 16

    var body: some View {
        HStack(spacing: 4) {
            HStack(spacing: 4) {
                Color.clear.frame(width: lights, height: 1)
                BarIcon(symbol: "chevron.left", label: "Back")
                BarIcon(symbol: "chevron.right", label: "Forward")
                ViewThatFits(in: .horizontal) {
                    Places()
                    PlaceMenu()
                }
                .padding(.leading, 10)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            SearchField(query: $query)
            HStack(spacing: 4) {
                Button {} label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus").font(.system(size: 13, weight: .regular))
                        Text(verbatim: "New").fontWeight(LightShellInk.emphasis)
                    }
                    .foregroundStyle(LightShellInk.text2)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.leading, 4)
                Image("LightShellMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 17, height: 19)
                    .frame(width: 30, height: 30)
                    .padding(.leading, 6)
                    .accessibilityLabel(Text(verbatim: "Your Marfa"))
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.leading, 20)
        .padding(.trailing, 12)
        .frame(height: 48)
    }
}

private struct BarIcon: View {
    let symbol: String
    let label: String

    var body: some View {
        Button {} label: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LightShellInk.text2)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label))
    }
}

private enum ShellPlace: String, CaseIterable, Identifiable {
    case home = "Home", items = "Items", views = "Views", collections = "Collections"
    var id: String { rawValue }
}

private struct Places: View {
    var body: some View {
        HStack(spacing: 2) {
            ForEach(ShellPlace.allCases) { place in
                PlaceLabel(title: place.rawValue, on: place == .items)
            }
        }
        .fixedSize()
    }
}

/// The bar's place where the window is too narrow for all four, as the canvas's narrow bar draws it.
private struct PlaceMenu: View {
    var body: some View {
        Menu {
            ForEach(ShellPlace.allCases) { place in
                Button { } label: { Text(verbatim: place.rawValue) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(verbatim: ShellPlace.items.rawValue)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold)).foregroundStyle(LightShellInk.text3)
                    .accessibilityHidden(true)
            }
            .modifier(PlaceShape(on: true))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

private struct PlaceLabel: View {
    let title: String
    let on: Bool

    var body: some View {
        Button {} label: { Text(verbatim: title).modifier(PlaceShape(on: on)) }
            .buttonStyle(.plain)
    }
}

private struct PlaceShape: ViewModifier {
    let on: Bool

    func body(content: Content) -> some View {
        content
            .fontWeight(LightShellInk.emphasis)
            .foregroundStyle(on ? LightShellInk.text : LightShellInk.text2)
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background { if on { RoundedRectangle(cornerRadius: 7).fill(.white).hairline(7) } }
            .contentShape(RoundedRectangle(cornerRadius: 7))
    }
}

private struct SearchField: View {
    @Binding var query: String
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 12, weight: .medium)).foregroundStyle(LightShellInk.text3)
            TextField(text: $query, prompt: Text(verbatim: "Search or jump to").foregroundStyle(LightShellInk.text3)) { EmptyView() }
                .textFieldStyle(.plain)
                .focused($focused)
            Text(verbatim: "⌘K").font(.system(size: 11)).foregroundStyle(LightShellInk.shortcut)
        }
        .padding(.leading, 9)
        .padding(.trailing, 6)
        .frame(width: 400, height: 28)
        .background(LightShellInk.sheet, in: RoundedRectangle(cornerRadius: 7))
        .hairline(7, 0.09)
        .background {
            // ⌘K puts the pointer in the field, as the frame's shortcut says.
            Button("") { focused = true }.keyboardShortcut("k", modifiers: .command).hidden()
        }
    }
}

// MARK: - The head row

private struct LightShellChips: View {
    let model: LightShellModel

    var body: some View {
        HStack(spacing: 2) {
            // As many type chips as the width holds, then More.
            ViewThatFits(in: .horizontal) {
                ForEach((0...model.chips.count).reversed(), id: \.self) { shown in
                    ChipRun(model: model, shown: shown)
                }
            }
            Spacer(minLength: 8)
            RoundIcon(symbol: "line.3.horizontal.decrease", label: "Filter")
            RoundIcon(symbol: "slider.horizontal.3", label: "Display")
        }
        .padding(.top, 14)
        .padding(.bottom, 10)
        .padding(.horizontal, 2)
    }
}

private struct ChipRun: View {
    let model: LightShellModel
    let shown: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(model.chips.prefix(shown)) { chip in
                Button { model.chosen = chip.type } label: { ChipLabel(chip: chip, on: model.chosen == chip.type) }
                    .buttonStyle(.plain)
            }
            let rest = Array(model.chips.dropFirst(shown)) + model.more
            // A type chosen from More takes its place, so the row says what the list holds.
            let picked = rest.first { $0.type != nil && $0.type == model.chosen }
            if !rest.isEmpty {
                Menu {
                    ForEach(rest) { chip in
                        Button { model.chosen = chip.type } label: { Text(verbatim: "\(chip.label)  \(chip.count.formatted())") }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if let picked {
                            Text(verbatim: picked.label).foregroundStyle(LightShellInk.text)
                            Text(verbatim: picked.count.formatted()).fontWeight(.regular).monospacedDigit().foregroundStyle(LightShellInk.text3)
                        } else {
                            Text(verbatim: "More")
                        }
                        Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold)).accessibilityHidden(true)
                    }
                    .fontWeight(LightShellInk.emphasis)
                    .foregroundStyle(LightShellInk.text2)
                    .padding(.horizontal, 11)
                    .frame(height: 28)
                    .background { if picked != nil { Capsule().fill(LightShellInk.selected) } }
                    .contentShape(Capsule())
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
            }
        }
        .fixedSize()
    }
}

private struct ChipLabel: View {
    let chip: LightShellModel.Chip
    let on: Bool

    var body: some View {
        HStack(spacing: 6) {
            Text(verbatim: chip.label).fontWeight(LightShellInk.emphasis).foregroundStyle(on ? LightShellInk.text : LightShellInk.text2)
            Text(verbatim: chip.count.formatted()).monospacedDigit().foregroundStyle(LightShellInk.text3)
        }
        .padding(.horizontal, 11)
        .frame(height: 28)
        .background { if on { Capsule().fill(LightShellInk.selected) } }
        .contentShape(Capsule())
    }
}

private struct RoundIcon: View {
    let symbol: String
    let label: String
    @State private var hovered = false

    var body: some View {
        Button {} label: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(hovered ? LightShellInk.text : LightShellInk.text2)
                .frame(width: 28, height: 28)
                .background { if hovered { Circle().fill(LightShellInk.fill) } }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .accessibilityLabel(Text(verbatim: label))
    }
}

// MARK: - The list

private struct LightShellList: View {
    let days: [LightShellModel.Day]
    let open: (ItemID) -> Void
    @State private var selected: ItemID?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(days) { day in
                    Text(verbatim: day.title)
                        .font(.system(size: 12, weight: LightShellInk.emphasis))
                        .foregroundStyle(LightShellInk.text3)
                        .padding(.horizontal, 12)
                        .padding(.top, 16)
                        .padding(.bottom, 6)
                    ForEach(day.rows) { row in
                        LightShellRow(row: row, selected: selected == row.id)
                            .onTapGesture(count: 2) { open(row.id) }
                            .onTapGesture { selected = row.id }
                            .accessibilityElement(children: .combine)
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { open(row.id) }
                    }
                }
            }
            .frame(maxWidth: 1080)
            .padding(.horizontal, 12)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
        }
        .scrollContentBackground(.hidden)
    }
}

private struct LightShellRow: View {
    let row: LightShellModel.Row
    let selected: Bool
    @State private var hovered = false

    var body: some View {
        HStack(spacing: 12) {
            icon
            Text(verbatim: row.title)
                .fontWeight(LightShellInk.emphasis)
                .lineLimit(1)
                .layoutPriority(2)
            if let context = row.context {
                // Whole where it fits; otherwise cut, but never to a stray letter.
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: context).lineLimit(1).fixedSize()
                    Text(verbatim: context).lineLimit(1).frame(minWidth: 56, alignment: .leading)
                }
                .foregroundStyle(LightShellInk.text3)
                .layoutPriority(1)
            }
            TierChip(tier: row.tier)
            Spacer(minLength: 0)
            Text(verbatim: row.type).foregroundStyle(LightShellInk.text2).lineLimit(1).frame(width: 104, alignment: .leading)
            Text(verbatim: row.source).foregroundStyle(LightShellInk.text2).lineLimit(1).frame(width: 150, alignment: .leading)
            Text(verbatim: row.time).monospacedDigit().foregroundStyle(LightShellInk.text3).lineLimit(1).frame(width: 60, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .frame(height: LightShellInk.iconsOnTint ? 42 : 38)
        .background {
            if selected || hovered { RoundedRectangle(cornerRadius: 8).fill(selected ? LightShellInk.selected : LightShellInk.hover) }
        }
        .contentShape(RoundedRectangle(cornerRadius: 8))
        .onHover { hovered = $0 }
    }
}

extension LightShellRow {
    /// The type's icon in its colour: bare, or on a 24 point tile with 5 points inside, 7 point corners and the colour
    /// at 13% over white.
    @ViewBuilder fileprivate var icon: some View {
        let color = LightShellInk.type(row.icon)
        if LightShellInk.iconsOnTint {
            Image(typeGlyph: row.icon)
                .resizable()
                .scaledToFit()
                .fontWeight(.regular)
                .padding(5)
                .frame(width: 24, height: 24)
                .foregroundStyle(color)
                .background {
                    RoundedRectangle(cornerRadius: 7).fill(Color.white)
                    RoundedRectangle(cornerRadius: 7).fill(color.opacity(0.13))
                }
        } else {
            Image(typeGlyph: row.icon)
                .resizable()
                .scaledToFit()
                .fontWeight(.regular)
                .frame(width: 15, height: 15)
                .frame(width: 16, height: 16)
                .foregroundStyle(color)
        }
    }
}

private struct TierChip: View {
    let tier: Tier

    var body: some View {
        Text(verbatim: tier == .feed ? "Feed" : "Library")
            .font(.system(size: 12, weight: LightShellInk.emphasis))
            .foregroundStyle(tier == .feed ? LightShellInk.accentText : LightShellInk.text2)
            .padding(.horizontal, 7)
            .frame(height: 20)
            .background(tier == .feed ? LightShellInk.feedFill : LightShellInk.fill, in: RoundedRectangle(cornerRadius: 6))
            .fixedSize()
    }
}
#endif
