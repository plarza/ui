import SwiftUI

// Coach 1, Floor: read it from the bench with the phone on the ground. Numbers as tall as the screen allows, the steps
// under your thumb, and lime means one thing: press this, or, filling the whole screen, you're resting.

private enum K {
    static let page = lit(0xFFFFFF, 0x000000), fg = lit(0x0B0B0C, 0xFFFFFF), soft = lit(0x55555B, 0xB4B4BB), faint = lit(0x74747B, 0x8C8C94), key = lit(0xEEEEF1, 0x1E1E21), line = lit(0xE2E2E6, 0x29292D)
}
private func big(_ s: CGFloat) -> Font { face(.mona, s, 800, width: 75, tabular: false) }
private func t(_ s: CGFloat, _ w: CGFloat = 500) -> Font { face(.onest, s, w, tabular: true) }

private struct Go: View { let title: String; var h: CGFloat = 92; var body: some View { Text(title).at(t(28, 700), .black).frame(maxWidth: .infinity).frame(height: h).background(lime, in: .rect(cornerRadius: 34, style: .continuous)) } }
private struct Week: View {
    var body: some View {
        HStack(spacing: 0) { ForEach(Array(weekDays.enumerated()), id: \.offset) { i, d in
            VStack(spacing: 5) { Text(d.0).at(t(13, 600), i == 4 ? K.fg : K.faint); Text(d.1).at(t(17, i == 4 ? 700 : 500), i == 4 ? K.page : K.fg).frame(width: 36, height: 36).background { if i == 4 { Circle().fill(K.fg) } }; HStack(spacing: 3) { if d.2.isEmpty { Circle().fill(.clear).frame(width: 7) }; ForEach(Array(d.2.enumerated()), id: \.offset) { _, c in if c.1 { Circle().fill(c.0).frame(width: 7) } else { Circle().strokeBorder(c.0, lineWidth: 1.75).frame(width: 7) } } }.frame(height: 7) }.frame(maxWidth: .infinity)
        } }
    }
}

struct FloorToday: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Week().padding(.top, 2)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Flat bench").at(t(30, 700), K.fg).tracking(-0.7)
                    HStack(alignment: .firstTextBaseline, spacing: 6) { Text("60").at(big(118), K.fg).tracking(-3); Text("× 11").at(big(58), K.soft).tracking(-1) }.padding(.top, -12)
                    HStack(spacing: 5) { Symbol(name: "arrow.up", size: 14, weight: .bold); Text("2.5 kg on Monday") }.at(t(16, 600), K.fg).padding(.top, -8)
                }
                Spacer(minLength: 0); Shape1(icon: "bench-press", size: 116).foregroundStyle(K.fg).padding(.top, 18)
            }.padding(.top, 20)
            K.line.frame(height: 1).padding(.top, 18)
            ForEach(plan.dropFirst()) { p in
                HStack(spacing: 14) { Shape1(icon: p.icon, size: 38).foregroundStyle(K.fg); Text(p.name.replacingOccurrences(of: "EZ lying triceps extension", with: "Lying triceps")).at(t(18, 600), K.fg).lineLimit(1); Spacer(); Text(p.kg).at(big(30), K.fg); Text("× \(p.reps)").at(big(24), K.soft).frame(width: 46, alignment: .leading) }.frame(height: 56)
            }
            K.line.frame(height: 1)
            HStack(spacing: 14) { Symbol(name: "checkmark.circle.fill", size: 24).foregroundStyle(lime, .black).frame(width: 38); Text("Easy run").at(t(18, 600), K.fg); Spacer(); Text("4.2").at(big(30), K.fg); Text("km").at(big(24), K.soft).frame(width: 46, alignment: .leading) }.frame(height: 60)
            Spacer(minLength: 8)
            HStack(spacing: 10) { ForEach(["clock.arrow.circlepath", "person.fill"], id: \.self) { Symbol(name: $0, size: 22, weight: .semibold).foregroundStyle(K.fg).frame(width: 64, height: 92).background(K.key, in: .rect(cornerRadius: 26, style: .continuous)) }; Go(title: "Start") }
        }.padding(.horizontal, 20).padding(.bottom, 4).background(K.page)
    }
}
private struct Dial: View {
    let value: String, unit: String, last: String
    var body: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomLeading) {
                Text(value).at(big(236), K.fg).tracking(value == "11" ? 4 : -4).lineLimit(1).fixedSize().frame(height: 176)
            }.frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 10) {
                Symbol(name: "plus", size: 30, weight: .bold).frame(width: 88, height: 82).background(K.key, in: .rect(cornerRadius: 28, style: .continuous)); Symbol(name: "minus", size: 30, weight: .bold).frame(width: 88, height: 82).background(K.key, in: .rect(cornerRadius: 28, style: .continuous))
            }.foregroundStyle(K.fg)
        }.frame(height: 176).overlay(alignment: .bottomLeading) { HStack(spacing: 10) { Text(unit).at(t(22, 700), K.fg); Text("last \(last)").at(t(22, 500), K.soft) }.offset(y: 34) }
    }
}
struct FloorSet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) { Shape1(icon: "bench-press", size: 46).foregroundStyle(K.fg); VStack(alignment: .leading, spacing: 0) { Text("Flat bench").at(t(26, 700), K.fg).tracking(-0.5); Text("Set 3 of 5").at(t(16, 600), K.soft) }; Spacer(); Symbol(name: "xmark", size: 19, weight: .bold).foregroundStyle(K.soft).frame(width: 44, height: 44) }
            HStack(spacing: 6) { ForEach(0..<5, id: \.self) { i in Capsule().fill(i < 2 ? K.fg : i == 2 ? K.fg.opacity(0.45) : K.line).frame(height: 8) } }.padding(.top, 10)
            Spacer(); Dial(value: "60", unit: "kg", last: "57.5"); Spacer(); Spacer(); Dial(value: "11", unit: "reps", last: "11"); Spacer(); Spacer()
            Go(title: "Done", h: 108)
        }.padding(.horizontal, 20).padding(.top, 2).padding(.bottom, 4).background(K.page)
    }
}
struct FloorRest: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Text("Rest").at(t(26, 700), .black); Spacer(); Symbol(name: "xmark", size: 19, weight: .bold).foregroundStyle(.black).frame(width: 44, height: 44) }
            Text("1:36").at(big(212), .black).tracking(1).lineLimit(1).fixedSize().frame(height: 190).padding(.top, 34).padding(.leading, -4)
            Spacer()
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) { Text("EZ curl").at(t(28, 700), .black).tracking(-0.5); Text("Set 3 of 5").at(t(18, 600), .black.opacity(0.72)); HStack(alignment: .firstTextBaseline, spacing: 8) { Text("31.6").at(big(104), .black).tracking(-3); Text("× 13").at(big(58), .black).tracking(-1) }.padding(.top, -4) }
                Spacer(minLength: 0)
            }.overlay(alignment: .topTrailing) { Shape1(icon: "ez-bar-curl", size: 108).foregroundStyle(.black).offset(y: -30) }
            HStack(spacing: 10) { ForEach(["+30 s", "Skip"], id: \.self) { Text($0).at(t(24, 700), $0 == "Skip" ? lime : .black).frame(maxWidth: .infinity).frame(height: 92).background($0 == "Skip" ? .black : .black.opacity(0.12), in: .rect(cornerRadius: 34, style: .continuous)) } }.padding(.top, 18)
        }.padding(.horizontal, 20).padding(.top, 2).padding(.bottom, 4)
        .background { GeometryReader { g in ZStack(alignment: .bottom) { Color(0xCBF78B); lime.frame(height: g.size.height * 0.6) } }.ignoresSafeArea() }
    }
}
struct FloorLift: View {
    private let days: [(String, String, String)] = [("Mon 21 Dec", "57.5", "11 11 11 10 10"), ("Tue 15 Dec", "57.5", "10 10 10 9 9"), ("Wed 9 Dec", "55", "11 11 11 11 10"), ("Thu 3 Dec", "55", "11 10 10 10 9")]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) { Symbol(name: "chevron.left", size: 20, weight: .bold).foregroundStyle(K.fg).frame(width: 30, height: 44, alignment: .leading); Text("Flat bench").at(t(26, 700), K.fg).tracking(-0.5); Spacer(); Shape1(icon: "bench-press", size: 46).foregroundStyle(K.fg) }.padding(.horizontal, 20)
            HStack(alignment: .bottom) { HStack(alignment: .firstTextBaseline, spacing: 6) { Text("78").at(big(190), K.fg).tracking(-6); Text("kg 1RM").at(t(20, 700), K.soft) }; Spacer(); VStack(alignment: .trailing, spacing: 0) { HStack(spacing: 3) { Symbol(name: "arrow.up", size: 20, weight: .heavy); Text("10").font(big(46)) }.foregroundStyle(K.fg); Text("since June").at(t(16, 600), K.soft) }.padding(.bottom, 32) }.frame(height: 172).padding(.horizontal, 20).padding(.top, 6)
            ZStack(alignment: .topTrailing) {
                Curve(v: plan[0].a1RM, lo: 60, hi: 80, area: true).fill(lime.opacity(0.22)); Curve(v: plan[0].a1RM, lo: 60, hi: 80).stroke(lit(0x5E9A0C, 0xA5F23C), style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }.frame(height: 190).padding(.top, 10).padding(.trailing, 24).overlay(alignment: .topTrailing) { Circle().fill(K.fg).frame(width: 18, height: 18).overlay { Circle().stroke(K.page, lineWidth: 4) }.offset(x: -15, y: 14) }
            HStack { ForEach(["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], id: \.self) { Text($0).at(t(14, 600), K.faint).frame(maxWidth: .infinity) } }.padding(.top, 8)
            VStack(spacing: 0) { ForEach(days, id: \.0) { d in HStack { Text(d.0).at(t(16, 500), K.soft).frame(width: 108, alignment: .leading); Text(d.1).at(big(34), K.fg); Spacer(); Text(d.2).at(t(18, 600), K.fg) }.frame(height: 60).overlay(alignment: .top) { K.line.frame(height: 1) } } }.padding(.horizontal, 20).padding(.top, 18)
            Spacer(minLength: 0)
        }.background(K.page)
    }
}
struct FloorRun: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RunMap(color: lime, drop: -0.0006).frame(height: 358).overlay(alignment: .topLeading) { Symbol(name: "chevron.left", size: 19, weight: .bold).foregroundStyle(K.fg).frame(width: 46, height: 46).background(K.page, in: .circle).padding(.leading, 20).padding(.top, 60) }
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .bottom, spacing: 6) { HStack(alignment: .firstTextBaseline, spacing: 6) { Text("4.2").at(big(150), K.fg).tracking(-2); Text("km").at(t(22, 700), K.soft) }; Spacer(); VStack(alignment: .trailing, spacing: 0) { Text("25:48").at(big(54), K.fg).tracking(0); Text("Easy run, Fri 7:10").at(t(15, 600), K.soft) }.padding(.bottom, 22) }.frame(height: 156, alignment: .bottom).padding(.top, 18)
                HStack { ForEach([("6:04", "per km"), ("148", "bpm"), ("43", "m up"), ("168", "steps/min")], id: \.1) { v, u in VStack(alignment: .leading, spacing: 0) { Text(v).at(big(36), K.fg); Text(u).at(t(14, 600), K.soft) }.frame(maxWidth: .infinity, alignment: .leading) } }.padding(.bottom, 14)
                ForEach(splits.prefix(4), id: \.0) { s in let p = s.1.split(separator: ":").map { Double($0)! }, sec = p[0] * 60 + p[1]
                    HStack(spacing: 12) { Text(s.0).at(t(17, 600), K.soft).frame(width: 14); GeometryReader { g in RoundedRectangle(cornerRadius: 9, style: .continuous).fill(s.0 == "4" ? lime : K.key).frame(width: g.size.width * (1 - (sec - 350) / 60)).overlay(alignment: .leading) { Text(s.1).at(big(26), s.0 == "4" ? .black : K.fg).padding(.leading, 12) } }.frame(height: 38); Text("\(s.2)").at(t(17, 600), K.soft) }.frame(height: 46) }
            }.padding(.horizontal, 20)
            Spacer(minLength: 0)
        }.ignoresSafeArea(edges: .top).background(K.page)
    }
}
