import SwiftUI
import AppKit

/// "Quiet Cinema": near-black graphite, content-first, glass only on floating controls.
enum DS {
    enum Color {
        static let bgBase = SwiftUI.Color(red: 0.055, green: 0.059, blue: 0.071)
        static let bgElevated = SwiftUI.Color(red: 0.086, green: 0.094, blue: 0.114)
        static let bgInset = SwiftUI.Color(red: 0.039, green: 0.043, blue: 0.051)
        static let textPrimary = SwiftUI.Color(red: 0.949, green: 0.953, blue: 0.961)
        static let textSecondary = SwiftUI.Color(red: 0.639, green: 0.655, blue: 0.690)
        static let textTertiary = SwiftUI.Color(red: 0.420, green: 0.435, blue: 0.471)
        static let separator = SwiftUI.Color.white.opacity(0.08)
        static let signalHiRes = SwiftUI.Color(red: 0.655, green: 0.545, blue: 0.980)
        static let signalGood = SwiftUI.Color(red: 0.204, green: 0.827, blue: 0.600)
    }
    enum Space {
        static let xs: CGFloat = 4, sm: CGFloat = 8, md: CGFloat = 12, lg: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 32
    }
    enum Radius {
        static let sm: CGFloat = 6, md: CGFloat = 10, lg: CGFloat = 14, xl: CGFloat = 20, artwork: CGFloat = 8
    }
    enum Motion {
        static let hover = Animation.easeOut(duration: 0.12)
        static let popover = Animation.spring(response: 0.30, dampingFraction: 0.90)
        static let view = Animation.spring(response: 0.35, dampingFraction: 0.85)
        static let hero = Animation.spring(response: 0.50, dampingFraction: 0.90)
    }
    enum Font {
        static let display = SwiftUI.Font.system(size: 34, weight: .bold)
        static let title1 = SwiftUI.Font.system(size: 26, weight: .semibold)
        static let title2 = SwiftUI.Font.system(size: 20, weight: .semibold)
        static let headline = SwiftUI.Font.system(size: 15, weight: .semibold)
        static let body = SwiftUI.Font.system(size: 13)
        static let callout = SwiftUI.Font.system(size: 12)
        static let caption = SwiftUI.Font.system(size: 11)
        static let mono = SwiftUI.Font.system(size: 12, weight: .medium, design: .monospaced)
        static let time = SwiftUI.Font.system(size: 12, weight: .medium).monospacedDigit()
    }
}

extension View {
    /// Liquid Glass on macOS 26+ (when built with the 26 SDK), material fallback otherwise.
    @ViewBuilder func glassSurface(cornerRadius: CGFloat = DS.Radius.lg) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
        #else
        self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        #endif
    }

    func hoverLift(_ scale: CGFloat = 1.03) -> some View { modifier(HoverLift(scale: scale)) }
}

private struct HoverLift: ViewModifier {
    let scale: CGFloat
    @State private var hovering = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(hovering ? scale : 1)
            .animation(DS.Motion.hover, value: hovering)
            .onHover { hovering = $0 }
    }
}

/// Hairline circular icon button used in transport bars.
struct IconButton: View {
    let symbol: String
    var size: CGFloat = 16
    var frame: CGFloat = 32
    var help: String = ""
    var action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .frame(width: frame, height: frame)
                .contentShape(Circle())
                .background(Circle().fill(Color.white.opacity(hovering ? 0.14 : 0)))
        }
        .buttonStyle(.plain)
        .foregroundStyle(DS.Color.textPrimary)
        .onHover { hovering = $0 }
        .animation(DS.Motion.hover, value: hovering)
        .help(help)
        .accessibilityLabel(help.isEmpty ? symbol : help)
    }
}

struct FormatBadge: View {
    let text: String
    var hiRes = false
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .padding(.horizontal, 6).padding(.vertical, 2)
            .foregroundStyle(hiRes ? DS.Color.signalHiRes : DS.Color.textSecondary)
            .background(RoundedRectangle(cornerRadius: 4).fill((hiRes ? DS.Color.signalHiRes : Color.white).opacity(0.14)))
    }
}

/// Async cover art with a graceful placeholder.
struct ArtworkView: View {
    let trackPath: String?
    var maxPixel = 400
    var cornerRadius = DS.Radius.artwork
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill).transition(.opacity)
            } else {
                LinearGradient(colors: [Color(white: 0.16), Color(white: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "music.note").font(.system(size: 28, weight: .light)).foregroundStyle(.white.opacity(0.25))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(.white.opacity(0.08)))
        .task(id: trackPath) {
            guard let p = trackPath else { image = nil; return }
            let img = await ArtworkLoader.shared.image(forTrackPath: p, maxPixel: maxPixel)
            withAnimation(.easeOut(duration: 0.2)) { image = img }
        }
    }
}
