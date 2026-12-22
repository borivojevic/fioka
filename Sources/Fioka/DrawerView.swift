import FiokaCore
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    static let ink = Color(hex: 0xF5F5F7)
    static let quiet = Color(hex: 0xA9A9AE)
    static let hover = Color(hex: 0x1D1D20)
    static let field = Color(hex: 0x2C2C30)
}

extension SpaceStyle {
    var color: Color { Color(hex: tint.hex) }
    var dim: Color { color.opacity(0.18) }
}

struct DrawerView: View {
    @ObservedObject var model: DrawerModel
    @AppStorage("showsHandle") private var showsHandle = true
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        let shape = DrawerShape(openness: model.isOpen ? 1 : 0, handleWidth: showsHandle ? DrawerMetrics.handle.width : 0)
        ZStack(alignment: .leading) {
            shape.fill(.black)
            content
                .frame(width: DrawerMetrics.width)
                .padding(.vertical, DrawerMetrics.innerCorner)
                .opacity(model.isOpen ? 1 : 0)
                .offset(x: model.isOpen ? 0 : -36)
                .mask(alignment: .leading) { shape }
                .allowsHitTesting(model.isOpen)
                .accessibilityHidden(!model.isOpen)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.colorScheme, .dark)
        .onChange(of: model.searchRequests) { isSearchFocused = true }
    }

    private var content: some View {
        VStack(spacing: 14) {
            search
            if model.isSearching {
                SearchResults(model: model)
            } else {
                pages
            }
            footer
        }
        .padding(.top, 18)
        .padding(.bottom, 12)
    }

    private var search: some View {
        TextField("", text: $model.query, prompt: Text("Search every Space").foregroundStyle(Color.quiet))
            .textFieldStyle(.plain)
            .font(.system(size: 15, weight: .regular))
            .foregroundStyle(Color.ink)
            .focused($isSearchFocused)
            .padding(.horizontal, 18)
            .frame(height: 42)
            .background(Color.field, in: Capsule())
            .padding(.leading, 12)
            .padding(.trailing, 18)
            .accessibilityLabel("Search every Space")
    }

    /// Every Space side by side. Only the current one and its neighbors are built.
    private var pages: some View {
        HStack(spacing: 0) {
            ForEach(Array(model.spaces.enumerated()), id: \.element.id) { index, space in
                Group {
                    if abs(index - model.index) <= 1 {
                        SpacePage(model: model, space: space, style: model.style(of: space))
                    } else {
                        Color.clear
                    }
                }
                .frame(width: DrawerMetrics.width)
                .accessibilityHidden(index != model.index)
            }
        }
        .offset(x: -CGFloat(model.index) * DrawerMetrics.width + model.drag)
        .frame(width: DrawerMetrics.width, alignment: .leading)
        .clipped()
    }

    private var footer: some View {
        VStack(spacing: 10) {
            notice
            HStack(spacing: 8) {
                SpaceTabs(model: model)
                Menu {
                    if model.isConnected {
                        Button("Refresh") { model.refresh() }
                    } else {
                        Button("Connect Raindrop…") { model.showSettings() }
                    }
                    Button("Settings…") { model.showSettings() }
                    Divider()
                    Button("Quit Fioka") { NSApp.terminate(nil) }
                } label: {
                    Image(systemName: "gearshape.fill").font(.system(size: 14)).foregroundStyle(Color.quiet)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .frame(width: 32, height: 40)
                .accessibilityLabel("Fioka menu")
            }
            .padding(.leading, 12)
            .padding(.trailing, 18)
        }
    }

    @ViewBuilder private var notice: some View {
        if case .failed(let message) = model.sync {
            Text(message).noticeStyle()
        } else if !model.isConnected {
            Button { model.showSettings() } label: {
                (Text("These are samples. ") + Text("Connect Raindrop").foregroundStyle(Color.ink).underline()).noticeStyle()
            }
            .buttonStyle(.plain)
        }
    }
}

private extension Text {
    func noticeStyle() -> some View {
        font(.system(size: 12)).foregroundStyle(Color.quiet).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 24)
    }
}

/// The Spaces at the bottom. The current one is wider and filled with its color.
private struct SpaceTabs: View {
    @ObservedObject var model: DrawerModel

    var body: some View {
        GeometryReader { room in
            let count = CGFloat(model.spaces.count)
            let narrow = min(50, (room.size.width - (count - 1) * 8) / (count + 0.6))
            HStack(spacing: 8) {
                ForEach(Array(model.spaces.enumerated()), id: \.element.id) { index, space in
                    let style = model.style(of: space)
                    let isCurrent = index == model.index
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) { model.go(to: index) }
                    } label: {
                        Image(systemName: style.symbol)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(isCurrent ? Color(hex: 0x14141A) : Color(hex: 0xC9C9CE))
                            .frame(width: max(20, isCurrent ? narrow * 1.6 : narrow), height: 40)
                            .background(isCurrent ? style.color : Color.hover, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .contextMenu { StyleMenu(model: model, space: space) }
                    .help(space.name)
                    .accessibilityLabel(space.name)
                    .accessibilityAddTraits(isCurrent ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 40)
    }
}

/// Right-click a Space to change how it looks.
private struct StyleMenu: View {
    @ObservedObject var model: DrawerModel
    let space: Space

    var body: some View {
        let style = model.style(of: space)
        Picker("Color", selection: Binding(get: { style.tint }, set: { model.setStyle(.init(tint: $0, symbol: style.symbol), of: space) })) {
            ForEach(SpaceStyle.Tint.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
        }
        Picker("Icon", selection: Binding(get: { style.symbol }, set: { model.setStyle(.init(tint: style.tint, symbol: $0), of: space) })) {
            ForEach(SpaceStyle.symbols, id: \.self) { Image(systemName: $0).tag($0) }
        }
    }
}
