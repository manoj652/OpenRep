import SwiftUI

/// Text field bound to a number that updates on every keystroke
/// (so ticking a set right after typing never loses the value).
struct NumberField: View {
    let placeholder: String
    @Binding var value: Double
    var allowsDecimal = true

    @State private var text = ""

    var body: some View {
        TextField(placeholder, text: $text)
            .keyboardType(allowsDecimal ? .decimalPad : .numberPad)
            .multilineTextAlignment(.center)
            .monospacedDigit()
            .onAppear { text = Self.format(value, allowsDecimal: allowsDecimal) }
            .onChange(of: text) { _, newText in
                if newText.isEmpty {
                    if value != 0 { value = 0 }
                } else if let parsed = Self.parse(newText), abs(parsed - value) > 0.0001 {
                    value = allowsDecimal ? parsed : parsed.rounded(.down)
                }
            }
            .onChange(of: value) { _, newValue in
                let shown = Self.parse(text) ?? 0
                if abs(shown - newValue) > 0.001 {
                    text = Self.format(newValue, allowsDecimal: allowsDecimal)
                }
            }
    }

    static func parse(_ text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
        guard !cleaned.isEmpty, let number = Double(cleaned), number.isFinite, number >= 0 else { return nil }
        return number
    }

    static func format(_ value: Double, allowsDecimal: Bool) -> String {
        guard value > 0 else { return "" }
        if !allowsDecimal { return String(Int(value)) }
        return value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }
}

/// Wraps chips onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews: subviews, width: proposal.width ?? .infinity)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(subviews: subviews, width: bounds.width)
        for row in rows {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
        }
    }

    private struct Row {
        var indices: [Int] = []
        var y: CGFloat = 0
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(subviews: Subviews, width maxWidth: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > maxWidth, !current.indices.isEmpty {
                rows.append(current)
                current = Row(y: current.y + current.height + spacing)
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

struct Chip: View {
    let text: String
    var prominent = false

    var body: some View {
        Text(text)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(prominent ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.12), in: Capsule())
            .foregroundStyle(prominent ? Color.accentColor : Color.primary)
    }
}

struct DifficultyBadge: View {
    let level: String

    var body: some View {
        Text(level.capitalized)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private var color: Color {
        switch level.lowercased() {
        case "beginner": .green
        case "intermediate": .orange
        case "advanced": .red
        default: .secondary
        }
    }
}

extension Int {
    /// "1 set", "3 sets". For nouns that take a plain "s".
    func counted(_ noun: String) -> String {
        "\(self) \(noun)\(self == 1 ? "" : "s")"
    }
}

extension TimeInterval {
    /// "4:05" or "1:02:09".
    var clockText: String {
        let pattern: Duration.TimeFormatStyle.Pattern = self >= 3600 ? .hourMinuteSecond : .minuteSecond
        return Duration.seconds(Int(Swift.max(0, self))).formatted(.time(pattern: pattern))
    }

    /// "1 hr 5 min".
    var shortDurationText: String {
        Duration.seconds(Int(Swift.max(0, self)))
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}

/// Credit line required by CC BY 4.0.
struct MoveKitAttribution: View {
    var body: some View {
        Text("Exercise data by [MoveKit](https://movekit.com), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}
