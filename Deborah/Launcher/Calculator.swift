import Foundation

/// 検索ランチャーに入力された計算式を計算する。
/// 使えるのは + - * / ^（べき乗）、%、かっこ。0.1 + 0.2 が 0.3 になるよう、10 進数（Decimal）で計算する。
enum Calculator {
    /// 結果として表示する有効桁数。
    private static let significantDigits = 15
    /// これより長い入力は計算式とみなさない。
    private static let maxLength = 200

    /// 計算式でなければ nil。「2026」や「-5」のような数だけの入力も、検索できるように nil にする。
    static func evaluate(_ text: String) -> Decimal? {
        guard text.count <= maxLength else { return nil }
        var parser = Parser(normalize(text))
        guard let value = parser.parse(), value.isFinite else { return nil }
        return value
    }

    /// 表示用。3 桁ごとに区切る。
    static func displayText(for value: Decimal) -> String {
        format(value, grouping: .automatic)
    }

    /// コピー用。ほかのアプリで数として扱えるよう、桁の区切りを付けない。
    static func copyText(for value: Decimal) -> String {
        format(value, grouping: .never)
    }

    private static func format(_ value: Decimal, grouping: Decimal.FormatStyle.Configuration.Grouping) -> String {
        let style = Decimal.FormatStyle(locale: Locale(identifier: "en_US"))
            .precision(.significantDigits(1...significantDigits))
        // 桁数が多すぎる数は 1.5E20 のように表す
        if value.magnitude >= pow(10, significantDigits) {
            return value.formatted(style.notation(.scientific))
        }
        return value.formatted(style.grouping(grouping))
    }

    /// 全角や、日本語入力のまま打った記号を半角にそろえ、空白を 1 つの区切りとして残す。
    private static func normalize(_ text: String) -> [Character] {
        var characters: [Character] = text.map { character in
            switch halfwidth(character) {
            case "×", "x", "X": "*"
            case "÷", "・": "/"
            case "ー", "−", "–", "‐": "-"
            case "、": ","
            case "。": "."
            case let character where character.isWhitespace: " "
            case let character: character
            }
        }
        while characters.last == " " { characters.removeLast() }
        // 「1 + 1 =」のように、最後に = を付けても計算する
        if characters.last == "=" { characters.removeLast() }
        return characters
    }

    /// 全角の英数字と記号（！〜～）を半角にする。3² のような上付きの数字は、32 と読み違えないよう変えない。
    private static func halfwidth(_ character: Character) -> Character {
        guard let scalar = character.unicodeScalars.first, character.unicodeScalars.count == 1,
              (0xFF01...0xFF5E).contains(scalar.value),
              let converted = Unicode.Scalar(scalar.value - 0xFEE0)
        else { return character }
        return Character(converted)
    }
}

/// 計算式を左から読みながら計算する。読めないところがあれば nil を返す。
private struct Parser {
    private struct Operand {
        var value: Decimal
        /// 「10%」のように % だけで書かれた値。1000 + 10% を 1100 にするために使う。
        var isPercent = false
    }

    private let characters: [Character]
    private var index = 0
    private var hasOperator = false

    init(_ characters: [Character]) {
        self.characters = characters
    }

    mutating func parse() -> Decimal? {
        guard let value = sum()?.value, peek() == nil, hasOperator else { return nil }
        return value
    }

    /// 空白を飛ばして、次の文字を見る。
    private mutating func peek() -> Character? {
        while index < characters.count, characters[index] == " " { index += 1 }
        return index < characters.count ? characters[index] : nil
    }

    private mutating func consume(_ candidates: Character...) -> Character? {
        guard let character = peek(), candidates.contains(character) else { return nil }
        index += 1
        return character
    }

    private mutating func sum() -> Operand? {
        guard var left = product() else { return nil }
        while let symbol = consume("+", "-") {
            guard let right = product() else { return nil }
            hasOperator = true
            let amount = right.isPercent && !left.isPercent ? left.value * right.value : right.value
            left.value = symbol == "+" ? left.value + amount : left.value - amount
        }
        return left
    }

    private mutating func product() -> Operand? {
        guard var left = signed() else { return nil }
        while let symbol = consume("*", "/") {
            guard let right = signed() else { return nil }
            hasOperator = true
            if symbol == "/", right.value.isZero { return nil }
            left = Operand(value: symbol == "*" ? left.value * right.value : left.value / right.value)
        }
        return left
    }

    private mutating func signed() -> Operand? {
        if let sign = consume("+", "-") {
            guard var operand = signed() else { return nil }
            if sign == "-" { operand.value.negate() }
            return operand
        }
        return power()
    }

    /// べき乗は右から計算する（2^3^2 は 2^9）。-2^2 は -(2^2) になる。
    private mutating func power() -> Operand? {
        guard let base = percent() else { return nil }
        guard consume("^") != nil else { return base }
        guard let exponent = signed(), let value = Self.power(base.value, exponent.value) else { return nil }
        hasOperator = true
        return Operand(value: value)
    }

    private mutating func percent() -> Operand? {
        guard var operand = primary() else { return nil }
        while consume("%") != nil {
            operand = Operand(value: operand.value / 100, isPercent: true)
        }
        return operand
    }

    private mutating func primary() -> Operand? {
        if consume("(") != nil {
            guard let operand = sum(), consume(")") != nil else { return nil }
            return Operand(value: operand.value)
        }
        return number()
    }

    private mutating func number() -> Operand? {
        guard peek() != nil else { return nil }
        var text = ""
        while index < characters.count, characters[index].isASCII,
              characters[index].isNumber || characters[index] == "." || characters[index] == "," {
            text.append(characters[index])
            index += 1
        }
        // 「1,000」のような 3 桁ごとの区切りだけを認める
        guard text.wholeMatch(of: /(\d+|\d{1,3}(,\d{3})+)(\.\d*)?|\.\d+/) != nil,
              let value = Decimal(string: text.replacing(",", with: ""), locale: Locale(identifier: "en_US_POSIX"))
        else { return nil }
        return Operand(value: value)
    }

    private static func power(_ base: Decimal, _ exponent: Decimal) -> Decimal? {
        let exponentValue = NSDecimalNumber(decimal: exponent).doubleValue
        guard abs(exponentValue) <= 1000 else { return nil }
        if let integer = Int(exactly: exponentValue) {
            let value = pow(base, abs(integer))
            guard integer < 0 else { return value }
            return value.isZero ? nil : 1 / value
        }
        let value = Foundation.pow(NSDecimalNumber(decimal: base).doubleValue, exponentValue)
        // 有効桁数に丸めた文字列から作り、2 進数の誤差を残さない
        return value.isFinite ? Decimal(string: String(format: "%.15g", value)) : nil
    }
}
