import SwiftUI

// Coach 2, Rack: built on the bar in front of you. Every weight is drawn as the plates to load, and a set is one tap:
// press the reps you got. No typing, no Done.

private enum K {
    static let page = lit(0xF2F2F5, 0x000000), card = lit(0xFFFFFF, 0x1A1A1D), key = lit(0xFFFFFF, 0x26262A), fg = lit(0x101012, 0xFFFFFF), soft = lit(0x5A5A60, 0xB2B2B9), faint = lit(0x6E6E75, 0x8F8F97), steel = lit(0xA3A3AB, 0x77777F), line = lit(0xE3E3E7, 0x2E2E33)
}
private func r(_ s: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: s, weight: w, design: .rounded).monospacedDigit() }
private struct Card<C: View>: View { var pad: CGFloat = 18; @ViewBuilder let c: C; var body: some View { VStack(alignment: .leading, spacing: 0) { c }.padding(pad).frame(maxWidth: .infinity, alignment: .leading).background(K.card, in: .rect(cornerRadius: 28, style: .continuous)) } }
private struct Side: View { let kg: Double, bar: Double; var body: some View { HStack(spacing: 6) { ForEach(Array(plates(kg, bar: bar).enumerated()), id: \.offset) { _, p in let c: UInt32 = [25: 0xD23A2E, 20: 0x2F6BD8, 15: 0xF0B51B, 10: 0x2E9D57, 5: 0xB9B9C0, 2.5: 0xD23A2E, 1.25: 0x8A8A92][p]!; Text(p.formatted()).at(r(15, .bold), p == 15 ? .black : .white).frame(minWidth: 34, minHeight: 34).background(Color(c), in: .circle) } } } }

struct RackToday: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { VStack(alignment: .leading, spacing: 0) { Text("Friday").at(r(36, .bold), K.fg); Text("5 lifts, 22 sets").at(r(17), K.soft) }; Spacer(); ForEach(["calendar", "clock.arrow.circlepath", "person.fill"], id: \.self) { Symbol(name: $0, size: 18, weight: .semibold).foregroundStyle(K.fg).frame(width: 46, height: 46).background(K.card, in: .circle) } }
            Card(pad: 0) {
                ForEach(Array(plan.enumerated()), id: \.element.id) { i, p in
                    let kg = Double(p.kg.replacingOccurrences(of: "+", with: ""))!, bar = p.name.hasPrefix("EZ") ? 6.6 : p.name == "Pull-up" ? 0 : 20.0
                    HStack(spacing: 14) {
                        Shape1(icon: p.icon, size: 44).foregroundStyle(K.fg)
                        VStack(alignment: .leading, spacing: 5) { Text(p.name).at(r(18), K.fg).lineLimit(1).minimumScaleFactor(0.7); if p.name == "Pull-up" { HStack(spacing: 5) { ForEach([20, 15], id: \.self) { q in RoundedRectangle(cornerRadius: 3).fill(Color(q == 20 ? 0x2F6BD8 : 0xF0B51B)).frame(width: 9, height: 26) } } } else { LoadedBar(kg: kg, bar: bar, height: 26, steel: K.steel).frame(width: 118) } }
                        Spacer(minLength: 4); VStack(alignment: .trailing, spacing: 0) { Text(p.kg).at(r(26, .bold), K.fg); Text("\(p.sets) × \(p.reps)").at(r(16), K.soft) }
                    }.padding(.horizontal, 18).frame(height: 92).overlay(alignment: .bottom) { if i < 4 && !p.joined { K.line.frame(height: 1).padding(.leading, 76) } }
                    .overlay(alignment: .bottomLeading) { if p.joined { Capsule().fill(K.steel).frame(width: 4, height: 26).offset(x: 38, y: 13) } }
                }
            }.padding(.top, 16)
            Card(pad: 16) { HStack(spacing: 14) { Symbol(name: "checkmark.circle.fill", size: 26).foregroundStyle(lit(0x4C8A06, 0xA5F23C)); Text("Easy run").at(r(18), K.fg); Spacer(); Text("4.2 km").at(r(20, .bold), K.fg) } }.padding(.top, 10)
            Spacer(minLength: 8)
            Text("Start").at(r(26, .bold), .black).frame(maxWidth: .infinity).frame(height: 76).background(lime, in: .capsule)
        }.padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 4).background(K.page)
    }
}
struct RackSet: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack { Symbol(name: "xmark", size: 17, weight: .bold).foregroundStyle(K.fg).frame(width: 46, height: 46).background(K.card, in: .circle); Spacer(); VStack(spacing: 0) { Text("Flat bench").at(r(20, .bold), K.fg); Text("Set 3 of 5").at(r(16), K.soft) }; Spacer(); Shape1(icon: "bench-press", size: 40).foregroundStyle(K.fg).frame(width: 46, height: 46) }
            LoadedBar(kg: 60, height: 168, steel: K.steel).padding(.horizontal, -16).padding(.top, 20)
            HStack(spacing: 0) {
                Symbol(name: "minus", size: 24, weight: .bold).foregroundStyle(K.fg).frame(width: 68, height: 68).background(K.key, in: .circle); Spacer()
                VStack(spacing: -4) { HStack(alignment: .firstTextBaseline, spacing: 5) { Text("60").at(r(92, .bold), K.fg); Text("kg").at(r(28, .bold), K.soft) }; HStack(spacing: 8) { Side(kg: 60, bar: 20); Text("each side").at(r(17), K.soft) } }; Spacer()
                Symbol(name: "plus", size: 24, weight: .bold).foregroundStyle(K.fg).frame(width: 68, height: 68).background(K.key, in: .circle)
            }.padding(.top, 14)
            Spacer()
            HStack { Text("Reps").at(r(20, .bold), K.fg); Spacer(); Text("Last 57.5 × 11").at(r(17), K.soft) }.padding(.horizontal, 6).padding(.bottom, 10)
            VStack(spacing: 10) {
                HStack(spacing: 10) { ForEach([8, 9, 10], id: \.self) { key($0) } }
                Text("11").at(r(66, .bold), .black).frame(maxWidth: .infinity).frame(height: 116).background(lime, in: .rect(cornerRadius: 34, style: .continuous))
                HStack(spacing: 10) { ForEach([12, 13, 14], id: \.self) { key($0) } }
            }
        }.padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 4).background(K.page)
    }
    private func key(_ n: Int) -> some View { Text("\(n)").at(r(34, .bold), K.fg).frame(maxWidth: .infinity).frame(height: 78).background(K.key, in: .rect(cornerRadius: 26, style: .continuous)) }
}
struct RackRest: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack { Symbol(name: "xmark", size: 17, weight: .bold).foregroundStyle(K.fg).frame(width: 46, height: 46).background(K.card, in: .circle); Spacer() }
            ZStack { Circle().stroke(K.line, lineWidth: 20); Circle().trim(from: 0, to: 0.6).stroke(lit(0x7CC414, 0xA5F23C), style: .init(lineWidth: 20, lineCap: .round)).rotationEffect(.degrees(-90)); VStack(spacing: -4) { Text("Rest").at(r(20), K.soft); Text("1:36").at(r(92, .bold), K.fg) } }.frame(width: 306, height: 306).padding(.top, 4)
            Spacer(minLength: 12)
            Card {
                HStack(spacing: 14) { Shape1(icon: "ez-bar-curl", size: 52).foregroundStyle(K.fg); VStack(alignment: .leading, spacing: 0) { Text("EZ curl").at(r(22, .bold), K.fg); Text("Set 3 of 5").at(r(16), K.soft) }; Spacer(); Text("31.6 × 13").at(r(30, .bold), K.fg) }
                LoadedBar(kg: 31.6, bar: 6.6, height: 92, steel: K.steel).padding(.top, 16); HStack(spacing: 8) { Spacer(); Side(kg: 31.6, bar: 6.6); Text("each side").at(r(17), K.soft); Spacer() }.padding(.top, 12)
            }
            HStack(spacing: 10) { ForEach(["+30 s", "Skip"], id: \.self) { Text($0).at(r(22, .bold), K.fg).frame(maxWidth: .infinity).frame(height: 76).background(K.key, in: .capsule) } }.padding(.top, 12)
        }.padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 4).background(K.page)
    }
}
struct RackLift: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Symbol(name: "chevron.left", size: 18, weight: .bold).foregroundStyle(K.fg).frame(width: 46, height: 46).background(K.card, in: .circle); Spacer(); Text("Flat bench").at(r(20, .bold), K.fg); Spacer(); Shape1(icon: "bench-press", size: 40).foregroundStyle(K.fg).frame(width: 46) }
            Card {
                HStack(alignment: .firstTextBaseline) { Text("78").at(r(64, .bold), K.fg); Text("kg 1RM").at(r(20), K.soft); Spacer(); Text("Top 38%").at(r(17, .bold), K.fg).padding(.horizontal, 12).frame(height: 34).background(K.line, in: .capsule) }
                LoadedBar(kg: 77.5, height: 84, steel: K.steel).padding(.vertical, 8)
                HStack(alignment: .bottom, spacing: 6) { ForEach(Array(plan[0].a1RM.enumerated()), id: \.offset) { i, v in RoundedRectangle(cornerRadius: 6, style: .continuous).fill(i == 11 ? lime : K.line).frame(height: (v - 58) / 21 * 150).overlay(alignment: .top) { if i % 3 == 2 { Text("\(Int(v))").at(r(13, .bold), i == 11 ? .black : K.fg).padding(.top, 5) } } } }.frame(height: 150, alignment: .bottom).padding(.top, 10)
                HStack { Text("Jul"); Spacer(); Text("Sep"); Spacer(); Text("Nov"); Spacer(); Text("Dec") }.at(r(14), K.faint).padding(.top, 8)
            }.padding(.top, 10)
            Card(pad: 0) { ForEach(Array([("Mon 21 Dec", "57.5", [11, 11, 11, 10, 10]), ("Tue 15 Dec", "57.5", [10, 10, 10, 9, 9]), ("Wed 9 Dec", "55", [11, 11, 11, 11, 10]), ("Thu 3 Dec", "55", [11, 10, 10, 10, 9])].enumerated()), id: \.offset) { i, d in HStack(spacing: 6) { VStack(alignment: .leading, spacing: 0) { Text("\(d.1) kg").at(r(19, .bold), K.fg); Text(d.0).at(r(14), K.soft) }; Spacer(); ForEach(Array(d.2.enumerated()), id: \.offset) { _, n in Text("\(n)").at(r(17, .bold), K.fg).frame(width: 36, height: 36).background(K.line, in: .circle) } }.padding(.horizontal, 18).frame(height: 68).overlay(alignment: .bottom) { if i < 3 { K.line.frame(height: 1).padding(.leading, 18) } } } }.padding(.top, 12)
            Spacer(minLength: 0)
        }.padding(.horizontal, 16).padding(.top, 4).background(K.page)
    }
}
struct RackRun: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Symbol(name: "chevron.left", size: 18, weight: .bold).foregroundStyle(K.fg).frame(width: 46, height: 46).background(K.card, in: .circle); Spacer(); VStack(spacing: 0) { Text("Easy run").at(r(20, .bold), K.fg); Text("Fri 25 Dec, 7:10").at(r(15), K.soft) }; Spacer(); Color.clear.frame(width: 46) }
            RunMap(color: lit(0x5E9A0C, 0xA5F23C)).frame(height: 214).clipShape(.rect(cornerRadius: 28, style: .continuous)).padding(.top, 10)
            HStack(spacing: 10) { ForEach([("4.2", "km"), ("25:48", "time"), ("6:04", "per km")], id: \.1) { v, u in VStack(alignment: .leading, spacing: 0) { Text(v).at(r(32, .bold), K.fg).lineLimit(1).minimumScaleFactor(0.8); Text(u).at(r(15), K.soft) }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(K.card, in: .rect(cornerRadius: 24, style: .continuous)) } }.padding(.top, 10)
            Card { HStack { Text("Pace").at(r(18, .bold), K.fg); Spacer(); Text("5:41 fastest").at(r(15), K.soft) }; Curve(v: paceNow, lo: 340, hi: 385, flip: true).stroke(lit(0x5E9A0C, 0xA5F23C), style: .init(lineWidth: 3.5, lineCap: .round)).frame(height: 76).padding(.top, 10) }.padding(.top, 10)
            Card { HStack { Text("Heart rate").at(r(18, .bold), K.fg); Spacer(); Text("148 average").at(r(15), K.soft) }; HStack(spacing: 4) { ForEach([(0.08, 0x3F8CFF, "2"), (0.2, 0x3CC46A, "8"), (0.52, 0xF0B51B, "13"), (0.2, 0xF07F24, "3")] as [(Double, UInt32, String)], id: \.1) { w, c, m in Text(m).at(r(15, .bold), .black).frame(width: 334 * w - 3, height: 40).background(Color(c), in: .rect(cornerRadius: 10, style: .continuous)) } }.padding(.top, 12); HStack { Text("Zone 1"); Spacer(); Text("minutes"); Spacer(); Text("Zone 4") }.at(r(14), K.soft).padding(.top, 8) }.padding(.top, 10)
            Card { HStack { ForEach(splits.prefix(4), id: \.0) { s in VStack(spacing: 0) { Text(s.1).at(r(20, .bold), K.fg); Text("km \(s.0)").at(r(14), K.soft) }.frame(maxWidth: .infinity) } } }.padding(.top, 10)
            Spacer(minLength: 0)
        }.padding(.horizontal, 16).padding(.top, 4).background(K.page)
    }
}
