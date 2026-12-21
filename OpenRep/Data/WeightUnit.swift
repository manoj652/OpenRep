import Foundation

enum WeightUnit: String, CaseIterable, Identifiable {
    case kg, lb

    static let storageKey = "weightUnit"
    static let poundsPerKilogram = 2.204_622_621_8

    var id: String { rawValue }
    var symbol: String { rawValue }

    static var localeDefault: WeightUnit {
        Locale.current.measurementSystem == .us ? .lb : .kg
    }

    func fromKg(_ kilograms: Double) -> Double {
        self == .kg ? kilograms : kilograms * Self.poundsPerKilogram
    }

    func toKg(_ value: Double) -> Double {
        self == .kg ? value : value / Self.poundsPerKilogram
    }

    /// "62.5 kg", without trailing zeros.
    func format(kg kilograms: Double, includeUnit: Bool = true) -> String {
        let value = fromKg(kilograms)
        let number = value.formatted(.number.precision(.fractionLength(0...1)))
        return includeUnit ? "\(number) \(symbol)" : number
    }

    /// Large totals like volume: "12,450 kg".
    func formatVolume(kg kilograms: Double) -> String {
        "\(fromKg(kilograms).formatted(.number.precision(.fractionLength(0)))) \(symbol)"
    }
}
