import SwiftUI

// MARK: - 配色

enum Theme {
    static let bg = Color(red: 0.957, green: 0.973, blue: 0.965)
    static let ink = Color(red: 0.055, green: 0.169, blue: 0.141)
    static let sub = Color(red: 0.44, green: 0.545, blue: 0.518)
    static let brand = Color(red: 0.059, green: 0.616, blue: 0.463)
    static let brand2 = Color(red: 0.063, green: 0.702, blue: 0.639)
    static let soft = Color(red: 0.933, green: 0.969, blue: 0.953)
    static let line = Color(red: 0.91, green: 0.94, blue: 0.93)
    static let warn = Color(red: 0.878, green: 0.322, blue: 0.322)
    static let amber = Color(red: 0.961, green: 0.62, blue: 0.043)
    static let purple = Color(red: 0.545, green: 0.361, blue: 0.965)
    static let blue = Color(red: 0.055, green: 0.647, blue: 0.914)
    static let red = Color(red: 0.937, green: 0.267, blue: 0.267)
    static let heroTop = Color(red: 0.043, green: 0.251, blue: 0.22)
    static let heroMid = Color(red: 0.071, green: 0.478, blue: 0.373)
}

// MARK: - 卡片容器

struct Card<Content: View>: View {
    var title: String?
    let content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let t = title {
                Text(t)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.ink)
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(18)
    }
}

// MARK: - 健康分环

struct ScoreRing: View {
    var value: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.16), lineWidth: 10)
            Circle()
                .trim(from: 0, to: max(0.002, min(1.0, value)))
                .stroke(
                    LinearGradient(colors: [Color(red: 0.5, green: 0.94, blue: 0.81), Theme.brand2],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.7), value: value)
        }
        .frame(width: 116, height: 116)
    }
}

// MARK: - 进度条

struct ThinBar: View {
    var percent: Double
    var color: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line)
                Capsule()
                    .fill(color)
                    .frame(width: max(0, min(1, percent)) * geo.size.width)
            }
        }
        .frame(height: 6)
    }
}

// MARK: - 小标签

struct TagPill: View {
    var text: String
    var on: Bool = false

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: on ? .semibold : .regular))
            .foregroundColor(on ? Theme.brand : Theme.sub)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(on ? Theme.soft : Theme.line.opacity(0.6))
            .cornerRadius(10)
    }
}
