import SwiftUI

// Coach 3, Ghost: you against last time. The session before runs beside this one as a grey line, set by set and
// kilometre by kilometre, and every screen says how far ahead you are.

private enum K {
    static let page = lit(0xFFFFFF, 0x0A0A0B), fg = lit(0x101113, 0xF7F7F8), soft = lit(0x57595F, 0xB1B3B9), faint = lit(0x73757B, 0x8D8F96), line = lit(0xE4E5E8, 0x2A2B2F), fill = lit(0xF2F3F5, 0x1A1B1E), ghost = lit(0xB3B5BB, 0x5E6067), run = lit(0x5E9A0C, 0xA5F23C)
}
private func o(_ s: CGFloat, _ w: CGFloat = 500) -> Font { face(.onest, s, w, tabular: true) }
/// Big numbers aren't set in columns, so the colon and the ones sit close.
private func n(_ s: CGFloat) -> Font { face(.onest, s, 700) }
private struct Up: View { let text: String; var size: CGFloat = 15; var body: some View { HStack(spacing: 3) { Symbol(name: "arrow.up", size: size * 0.82, weight: .heavy); Text(text).font(o(size, 700)) }.foregroundStyle(K.run) } }
private struct Go: View { let title: String; var body: some View { Text(title).at(o(24, 700), .black).frame(maxWidth: .infinity).frame(height: 80).background(lime, in: .capsule) } }
/// Kilos moved so far, this session over the last.
private struct Race: View {
    var sets = 5, height: CGFloat = 120
    private let last = [0.0, 632, 1012, 1645, 2024, 2656, 3036, 3611, 3989, 4566, 4947], now = [0.0, 660, 1071, 1731, 2142, 2802]
    var body: some View {
        GeometryReader { g in
            let x = { (i: Int) in g.size.width * Double(i) / 10 }, y = { (v: Double) in g.size.height * (1 - v / 5300) }, n = min(sets, 5)
            Path { p in p.move(to: .init(x: 0, y: y(0))); for i in 1...10 { p.addLine(to: .init(x: x(i), y: y(last[i]))) } }.stroke(K.ghost, style: .init(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: [1, 7]))
            Path { p in p.move(to: .init(x: 0, y: y(0))); for i in 1...n { p.addLine(to: .init(x: x(i), y: y(now[i]))) } }.stroke(K.run, style: .init(lineWidth: 6, lineCap: .round, lineJoin: .round))
            Circle().fill(K.run).frame(width: 18, height: 18).overlay { Circle().stroke(K.page, lineWidth: 4) }.position(x: x(n), y: y(now[n]))
        }.frame(height: height)
    }
}

struct GhostToday: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) { VStack(alignment: .leading, spacing: 0) { Text("Push and pull").at(o(34, 700), K.fg).tracking(-0.9); Text("Friday 25 December").at(o(17), K.soft) }; Spacer(); Symbol(name: "person.fill", size: 17).foregroundStyle(K.fg).frame(width: 44, height: 44).background(K.fill, in: .circle) }
            HStack(spacing: 0) { ForEach(Array(weekDays.enumerated()), id: \.offset) { i, d in VStack(spacing: 6) { Text(d.0).at(o(14, i == 4 ? 700 : 500), i == 4 ? K.fg : K.faint); RoundedRectangle(cornerRadius: 4, style: .continuous).fill(d.2.isEmpty ? K.line : d.2[0].1 ? K.run : K.ghost.opacity(0.5)).frame(height: d.2.isEmpty ? 4 : 26) }.frame(maxWidth: .infinity, alignment: .bottom).padding(.horizontal, 5).frame(height: 54, alignment: .bottom) } }.padding(.top, 16)
            VStack(spacing: 0) {
                ForEach(plan) { p in
                    HStack(spacing: 14) {
                        Shape1(icon: p.icon, size: 42).foregroundStyle(K.fg)
                        VStack(alignment: .leading, spacing: 1) { Text(p.name).at(o(17, 600), K.fg).lineLimit(1).minimumScaleFactor(0.6); HStack(spacing: 8) { Text("\(p.sets) sets").at(o(15), K.soft); if let u = p.up { Up(text: u) } else { Text("Same").at(o(15, 600), K.faint) } } }
                        Spacer(minLength: 4)
                        Curve(v: p.a1RM, lo: p.a1RM.first! - 1, hi: p.a1RM.last! + 1).stroke(K.ghost, style: .init(lineWidth: 2.5, lineCap: .round, lineJoin: .round)).frame(width: 34, height: 24)
                        VStack(alignment: .trailing, spacing: 0) { Text(p.kg).at(o(23, 700), K.fg); Text("× \(p.reps)").at(o(16, 600), K.soft) }.frame(width: 62, alignment: .trailing)
                    }.frame(height: 78).overlay(alignment: .top) { K.line.frame(height: 1) }
                }
            }.padding(.top, 18)
            HStack(spacing: 14) { Symbol(name: "checkmark", size: 18, weight: .heavy).foregroundStyle(K.run).frame(width: 42); Text("Easy run").at(o(17, 600), K.fg); Up(text: "7 s/km"); Spacer(); Text("4.2 km").at(o(20, 700), K.fg) }.frame(height: 58).overlay(alignment: .top) { K.line.frame(height: 1) }
            Spacer(minLength: 0); Go(title: "Start")
        }.padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 4).background(K.page)
    }
}
struct GhostSet: View {
    private let rows: [(String, String, Int)] = [("60 × 11", "57.5 × 11", 0), ("60 × 11", "57.5 × 11", 0), ("60 × 11", "57.5 × 11", 1), ("60 × 11", "57.5 × 10", 2), ("60 × 11", "57.5 × 10", 2)]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) { Shape1(icon: "bench-press", size: 44).foregroundStyle(K.fg); Text("Flat bench").at(o(26, 700), K.fg).tracking(-0.5); Spacer(); Symbol(name: "xmark", size: 18, weight: .bold).foregroundStyle(K.fg).frame(width: 44, height: 44).background(K.fill, in: .circle) }
            Race(sets: 4, height: 96).padding(.top, 14)
            HStack { Up(text: "118 kg ahead", size: 18); Spacer(); Text("set 5 of 22").at(o(16), K.soft) }.padding(.top, 8)
            Spacer()
            HStack(alignment: .bottom, spacing: 0) { col("60", "kg", "57.5"); col("11", "reps", "11") }
            HStack(spacing: 10) { ForEach(0..<2, id: \.self) { _ in HStack(spacing: 0) { Symbol(name: "minus", size: 24, weight: .bold).frame(maxWidth: .infinity, maxHeight: .infinity); K.line.frame(width: 1.5, height: 32); Symbol(name: "plus", size: 24, weight: .bold).frame(maxWidth: .infinity, maxHeight: .infinity) }.foregroundStyle(K.fg).frame(height: 72).background(K.fill, in: .capsule) } }.padding(.top, 16)
            Spacer()
            VStack(spacing: 0) { ForEach(Array(rows.enumerated()), id: \.offset) { i, s in HStack { Text("\(i + 1)").at(o(17, 600), K.faint).frame(width: 28, alignment: .leading); Text(s.0).at(o(19, s.2 == 1 ? 700 : 600), s.2 == 2 ? K.faint : K.fg); Spacer(); Text(s.1).at(o(17), K.soft); Group { if s.2 == 0 { Symbol(name: "checkmark", size: 16, weight: .heavy).foregroundStyle(K.run) } else { Color.clear } }.frame(width: 34, height: 20, alignment: .trailing) }.padding(.horizontal, 14).frame(height: 40).background(s.2 == 1 ? K.fill : .clear, in: .rect(cornerRadius: 12, style: .continuous)) } }.padding(.horizontal, -14)
            Go(title: "Done").padding(.top, 14)
        }.padding(.horizontal, 20).padding(.top, 2).padding(.bottom, 4).background(K.page)
    }
    private func col(_ v: String, _ u: String, _ last: String) -> some View { VStack(alignment: .leading, spacing: -6) { Text("last \(last)").at(o(18, 600), K.soft); HStack(alignment: .firstTextBaseline, spacing: 5) { Text(v).at(n(112), K.fg).tracking(-4).fixedSize(); Text(u).at(o(20, 700), K.soft) } }.frame(maxWidth: .infinity, alignment: .leading) }
}
struct GhostRest: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Text("Rest").at(o(26, 700), K.fg); Spacer(); Symbol(name: "xmark", size: 18, weight: .bold).foregroundStyle(K.fg).frame(width: 44, height: 44).background(K.fill, in: .circle) }
            Text("1:36").at(n(172), K.fg).tracking(-7).lineLimit(1).fixedSize().frame(height: 150).padding(.top, 6).padding(.leading, -6)
            GeometryReader { g in Capsule().fill(K.line).overlay(alignment: .leading) { Capsule().fill(lime).frame(width: g.size.width * 0.6) } }.frame(height: 14).padding(.top, 10)
            Race(sets: 5, height: 150).padding(.top, 30)
            HStack { Up(text: "146 kg ahead", size: 22); Spacer(); Text("last Monday").at(o(17), K.soft) }.padding(.top, 12)
            Spacer()
            HStack(spacing: 14) { Shape1(icon: "ez-bar-curl", size: 64).foregroundStyle(K.fg); VStack(alignment: .leading, spacing: 0) { Text("EZ curl").at(o(22, 700), K.fg); Text("Set 3 of 5").at(o(16), K.soft) }; Spacer(); VStack(alignment: .trailing, spacing: 0) { Text("31.6 × 13").at(o(30, 700), K.fg).tracking(-0.8); Text("last 31.6 × 12").at(o(16), K.soft) } }.padding(16).background(K.fill, in: .rect(cornerRadius: 26, style: .continuous))
            HStack(spacing: 10) { ForEach(["+30 s", "Skip"], id: \.self) { Text($0).at(o(21, 700), K.fg).frame(maxWidth: .infinity).frame(height: 72).background(K.fill, in: .capsule) } }.padding(.top, 10)
        }.padding(.horizontal, 20).padding(.top, 2).padding(.bottom, 4).background(K.page)
    }
}
struct GhostLift: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) { Symbol(name: "chevron.left", size: 19, weight: .bold).foregroundStyle(K.fg).frame(width: 26, height: 44, alignment: .leading); Text("Flat bench").at(o(26, 700), K.fg).tracking(-0.5); Spacer(); Shape1(icon: "bench-press", size: 44).foregroundStyle(K.fg) }.padding(.horizontal, 20)
            HStack(alignment: .firstTextBaseline, spacing: 8) { Text("78").at(n(96), K.fg).tracking(-4); Text("kg 1RM").at(o(19, 600), K.soft); Spacer(); Up(text: "10 kg", size: 22) }.padding(.horizontal, 20)
            ZStack { VStack { ForEach([80, 75, 70, 65], id: \.self) { v in HStack(spacing: 8) { K.line.frame(height: 1); Text("\(v)").at(o(13), K.faint).frame(width: 22) }; if v != 65 { Spacer() } } }.padding(.trailing, 14)
                Curve(v: plan[0].a1RM, lo: 65, hi: 80, area: true).fill(LinearGradient(colors: [K.run.opacity(0.28), K.run.opacity(0)], startPoint: .top, endPoint: .bottom)).padding(.trailing, 46).padding(.vertical, 8)
                Curve(v: plan[0].a1RM, lo: 65, hi: 80).stroke(K.run, style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round)).padding(.trailing, 46).padding(.vertical, 8) }.frame(height: 268)
            HStack { ForEach(["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], id: \.self) { Text($0).at(o(14), K.faint).frame(maxWidth: .infinity) } }.padding(.trailing, 46).padding(.top, 8)
            VStack(spacing: 0) { ForEach([("Mon 21 Dec", "57.5 × 11 11 11 10 10", "2 kg"), ("Tue 15 Dec", "57.5 × 10 10 10 9 9", "1 kg"), ("Wed 9 Dec", "55 × 11 11 11 11 10", "1 kg"), ("Thu 3 Dec", "55 × 11 10 10 10 9", ""), ("Fri 27 Nov", "52.5 × 11 11 11 11 11", "2 kg")], id: \.0) { d in HStack { VStack(alignment: .leading, spacing: 0) { Text(d.1).at(o(18, 600), K.fg); Text(d.0).at(o(15), K.soft) }; Spacer(); if !d.2.isEmpty { Up(text: d.2, size: 17) } }.frame(height: 62).overlay(alignment: .top) { K.line.frame(height: 1) } } }.padding(.horizontal, 20).padding(.top, 18)
            Spacer(minLength: 0)
        }.padding(.top, 2).background(K.page)
    }
}
struct GhostRun: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RunMap(color: K.run, drop: -0.0008, span: 0.018).frame(height: 296).overlay(alignment: .topLeading) { Symbol(name: "chevron.left", size: 18, weight: .bold).foregroundStyle(K.fg).frame(width: 44, height: 44).background(K.page, in: .circle).padding(.leading, 20).padding(.top, 60) }
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) { Text("4.2 km").at(o(44, 700), K.fg).tracking(-1.4); Spacer(); Text("25:48").at(o(30, 700), K.fg) }.padding(.top, 14)
                HStack { Text("Easy run, Friday 7:10").at(o(16), K.soft); Spacer(); Up(text: "29 s", size: 17) }
                HStack { ForEach([("6:04", "per km"), ("148", "bpm"), ("43", "m up")], id: \.1) { v, u in HStack(alignment: .firstTextBaseline, spacing: 4) { Text(v).at(o(20, 700), K.fg); Text(u).at(o(15), K.soft) }; if u != "m up" { Spacer() } } }.padding(.top, 14)
                ZStack { Curve(v: climb, lo: 0, hi: 130, area: true).fill(K.fg.opacity(0.07)); Curve(v: paceLast, lo: 340, hi: 392, flip: true).stroke(K.ghost, style: .init(lineWidth: 2.5, lineCap: .round, dash: [1, 6])); Curve(v: paceNow, lo: 340, hi: 392, flip: true).stroke(K.run, style: .init(lineWidth: 4.5, lineCap: .round)) }.frame(height: 120).padding(.top, 18).padding(.horizontal, -20)
                HStack(spacing: 16) { HStack(spacing: 6) { Capsule().fill(K.run).frame(width: 18, height: 4); Text("Today") }; HStack(spacing: 6) { Capsule().fill(K.ghost).frame(width: 18, height: 4); Text("Monday") }; Spacer() }.at(o(15), K.soft).padding(.top, 8).padding(.bottom, 12)
                ForEach(splits.prefix(4), id: \.0) { s in HStack { Text("km \(s.0)").at(o(16), K.soft).frame(width: 60, alignment: .leading); Text(s.1).at(o(19, 700), K.fg); Spacer(); Text("\(s.2) bpm").at(o(16), K.soft); Group { if s.3 < 0 { Up(text: "\(Int(-s.3)) s", size: 16) } else { Text("+\(Int(s.3)) s").at(o(16, 600), K.faint) } }.frame(width: 64, alignment: .trailing) }.frame(height: 42).overlay(alignment: .top) { K.line.frame(height: 1) } }
            }.padding(.horizontal, 20)
            Spacer(minLength: 0)
        }.ignoresSafeArea(edges: .top).background(K.page)
    }
}
