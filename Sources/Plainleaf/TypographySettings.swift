import SwiftUI

struct BlockSpacing: Codable, Equatable {
    static let limits = 0...100
    var before: Int
    var after: Int
}

struct TypographySettings: Equatable, RawRepresentable {
    static let key = "previewTypography"
    static let levels = 1...6
    var headings = Array(repeating: BlockSpacing(before: 0, after: 12), count: levels.count)

    init() {}

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.headings == rhs.headings
    }

    init?(rawValue: String) {
        guard let sections = try? JSONDecoder().decode([String: [BlockSpacing]].self, from: Data(rawValue.utf8)),
              let values = sections["headings"], values.count == Self.levels.count,
              values.allSatisfy({ BlockSpacing.limits.contains($0.before) && BlockSpacing.limits.contains($0.after) })
        else { return nil }
        headings = values
    }

    var rawValue: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(["headings": headings]) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

struct TypographyView: View {
    @Binding var fontSize: Double
    @AppStorage(TypographySettings.key) private var typography = TypographySettings()

    var body: some View {
        Form {
            Section("General") {
                Slider(value: $fontSize, in: 10...32, step: 1) {
                    Text("Editor font size: \(Int(fontSize)) pt")
                }
                Button("Reset Font Size") { fontSize = 15 }
            }
            Section("Heading Spacing") {
                Grid(alignment: .leading, horizontalSpacing: 28, verticalSpacing: 10) {
                    GridRow {
                        Text("Heading")
                        Text("Before (pt)")
                        Text("After (pt)")
                    }.foregroundStyle(.secondary)
                    ForEach(TypographySettings.levels, id: \.self) { level in
                        GridRow {
                            Text("H\(level)")
                            SpacingField(label: "H\(level) before, points", value: $typography.headings[level - 1].before)
                            SpacingField(label: "H\(level) after, points", value: $typography.headings[level - 1].after)
                        }
                    }
                }
                Text("Applies to all previews, including Split view. Enter 0–100 pt.")
                    .font(.callout).foregroundStyle(.secondary)
                Button("Reset Heading Spacing") {
                    typography.headings = TypographySettings().headings
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 480)
    }
}

private struct SpacingField: View {
    let label: String
    @Binding var value: Int
    private static let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.allowsFloats = false
        formatter.minimum = NSNumber(value: BlockSpacing.limits.lowerBound)
        formatter.maximum = NSNumber(value: BlockSpacing.limits.upperBound)
        return formatter
    }()

    var body: some View {
        HStack(spacing: 4) {
            TextField(label, value: $value, formatter: Self.formatter)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 54)
            Stepper(label, value: $value, in: BlockSpacing.limits)
                .labelsHidden()
        }
    }
}
