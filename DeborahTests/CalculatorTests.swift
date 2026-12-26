import Foundation
import Testing

struct CalculatorTests {
    @Test(arguments: [
        ("1 + 1", "2"),
        ("1+1=", "2"),
        ("2+3*4", "14"),
        ("(2+3)*4", "20"),
        ("10/4", "2.5"),
        ("3 - -2", "5"),
        (".5+.5", "1"),
        ("1-1", "0"),
        // 10 進数で計算し、誤差を出さない
        ("0.1+0.2", "0.3"),
        ("1/3", "0.333333333333333"),
        ("2/3", "0.666666666666667"),
        // べき乗は右から計算し、符号より先に計算する
        ("2^10", "1,024"),
        ("2^3^2", "512"),
        ("-2^2", "-4"),
        ("2^-1", "0.5"),
        // % は、足し算と引き算では左の値に対する割合になる
        ("1000+10%", "1,100"),
        ("1000-10%", "900"),
        ("200*10%", "20"),
        ("10%+5%", "0.15"),
        // 全角と、日本語入力のまま打った記号
        ("１＋１", "2"),
        ("（１＋２）＊３", "9"),
        ("3 × 4 ÷ 2", "6"),
        ("3x4", "12"),
        ("6・2", "3"),
        ("5ー3", "2"),
        // 桁の区切りと、桁数の多い数
        ("1,000*3", "3,000"),
        ("123456789*1000", "123,456,789,000"),
        ("99999999*99999999", "9.9999998E15"),
        ("1/1000000000000", "0.000000000001"),
    ])
    func evaluates(expression: String, expected: String) throws {
        let value = try #require(Calculator.evaluate(expression))
        #expect(Calculator.displayText(for: value) == expected)
    }

    @Test(arguments: [
        // 数だけ、または言葉は検索に使う
        "", "2026", "-5", "50%", "xcode", "x", "c++", "iphone 15", "a4 + b5",
        // 途中の式や、読めない式
        "1 +", "=", "*", "(1+2", "1+2)", "1 2+3", "1,00+1", "1.2.3+1",
        // 上付きの数字を 32 と読み違えない
        "3²+1",
        // 計算できないもの
        "1/0", "1/(1-1)", "0^-1", "(-8)^0.5", "10^1000",
    ])
    func rejects(text: String) {
        #expect(Calculator.evaluate(text) == nil)
    }

    @Test func rejectsTooLongText() {
        #expect(Calculator.evaluate(String(repeating: "(", count: 100_000)) == nil)
    }

    @Test func copiesWithoutGroupingSeparators() throws {
        let value = try #require(Calculator.evaluate("1,000*3"))
        #expect(Calculator.copyText(for: value) == "3000")
    }
}
