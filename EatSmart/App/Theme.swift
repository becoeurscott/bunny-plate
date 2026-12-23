import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    static let ink = Color(hex: 0x17171A)
    static let canvas = Color(hex: 0xF6F6F8)
    static let brand = Color(hex: 0x27845B)
    static let brandDark = Color(hex: 0x185C40)
    static let lavender = Color(hex: 0x8F87E8)
    static let amber = Color(hex: 0xF0BE5A)
    static let carrot = Color(hex: 0xF08A24)
    static let warning = Color(hex: 0xE5A43B)
    static let danger = Color(hex: 0xD9534F)
}

/// Full-width black pill, as on the welcome screen.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Color.ink.opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.3), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Color.ink.opacity(configuration.isPressed ? 0.12 : 0.06), in: Capsule())
            .contentShape(Capsule())
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}
extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

struct Card<Content: View>: View {
    var padding: CGFloat = 16
    var color: Color = .white
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// A recipe photo with rounded corners; falls back to the emoji when a recipe has no photo.
struct FoodTile: View {
    let emoji: String
    var photo: String?
    var size: CGFloat = 64
    var body: some View {
        Group {
            if let photo, let image = UIImage(named: "food-" + photo) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Text(emoji).font(.system(size: size * 0.52)).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.canvas)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct Ring: View {
    var progress: Double
    var color: Color = .brand
    var lineWidth: CGFloat = 10
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.snappy, value: progress)
        }
    }
}

struct MacroBar: View {
    let label: String
    let value: Double
    let target: Int
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label).font(.subheadline.weight(.medium))
                Spacer()
                Text("\(Int(value)) / \(target) g").font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
            }
            ProgressView(value: min(value, Double(max(target, 1))), total: Double(max(target, 1))).tint(color)
        }
        .accessibilityElement(children: .combine)
    }
}

struct Chip: View {
    let text: String
    var symbol: String?
    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol) }
            Text(text)
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.white.opacity(0.75), in: Capsule())
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.system(.title3, design: .rounded, weight: .heavy)).frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension Color {
    static let peach = Color(hex: 0xFFE3C2)
    static let lilac = Color(hex: 0xE4E1FD)
    static let mint = Color(hex: 0xD5F0DF)
    static let butter = Color(hex: 0xFFEDBD)
    static let sky = Color(hex: 0xD3EBFF)
}

extension MealType {
    var tint: Color {
        switch self {
        case .breakfast: .butter
        case .lunch: .mint
        case .dinner: .lilac
        case .snack: .peach
        }
    }
}

extension Aisle {
    var tint: Color {
        switch self {
        case .protein: .peach
        case .carbs: .butter
        case .produce: .mint
        case .dairy: .sky
        case .pantry: .lilac
        }
    }
    var emoji: String {
        switch self {
        case .protein: "🍗"
        case .carbs: "🍞"
        case .produce: "🥦"
        case .dairy: "🥛"
        case .pantry: "🫙"
        }
    }
}

extension View {
    /// A colour glow at the top that fades into the app's light grey. Each tab has its own colour.
    func joyBackground(_ color: Color) -> some View {
        background {
            LinearGradient(stops: [.init(color: color, location: 0), .init(color: .canvas, location: 0.45)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
    }

    func joyCard(_ color: Color, padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

struct MacroTile: View {
    let label: String
    let value: Double
    let target: Int
    let color: Color
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption.weight(.semibold))
            (Text("\(Int(value))").font(.system(.title3, design: .rounded, weight: .heavy))
                + Text(" / \(target) g").font(.caption))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            ProgressView(value: min(value, Double(max(target, 1))), total: Double(max(target, 1))).tint(color)
        }
        .foregroundStyle(Color.ink)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// One number with a label on a coloured tile.
struct StatTile: View {
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value).font(.system(.headline, design: .rounded, weight: .heavy)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption).opacity(0.75)
        }
        .foregroundStyle(Color.ink)
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
