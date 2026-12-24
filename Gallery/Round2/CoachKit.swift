import SwiftUI
import MapKit

let lime = Color(0xA5F23C)
/// The demo session, as Coach plans it today for the sample lifter. `last` is the session before, invented.
struct Plan: Identifiable { let name: String, icon: String, sets: Int, kg: String, reps: Int, last: String, was: Int, up: String?, joined: Bool, a1RM: [Double]; var id: String { name } }
let plan: [Plan] = [
    Plan(name: "Flat bench", icon: "bench-press", sets: 5, kg: "60", reps: 11, last: "57.5", was: 11, up: "2.5 kg", joined: true, a1RM: [68, 69, 69, 71, 70, 72, 73, 73, 75, 74, 76, 78.6]),
    Plan(name: "EZ curl", icon: "ez-bar-curl", sets: 5, kg: "31.6", reps: 13, last: "31.6", was: 12, up: "1 rep", joined: false, a1RM: [38, 38, 39, 39, 40, 41, 41, 42, 42, 43, 44, 45]),
    Plan(name: "Pull-up", icon: "pull-ups", sets: 5, kg: "+35", reps: 10, last: "+32.5", was: 10, up: "2.5 kg", joined: true, a1RM: [40, 42, 41, 43, 45, 45, 46, 48, 47, 49, 50, 51]),
    Plan(name: "EZ lying triceps extension", icon: "lying-tricep-extension", sets: 5, kg: "21.6", reps: 14, last: "21.6", was: 14, up: nil, joined: false, a1RM: [27, 27, 28, 28, 29, 29, 30, 30, 30, 31, 31, 31]),
    Plan(name: "EZ upright row", icon: "upright-row", sets: 2, kg: "46.6", reps: 12, last: "44.1", was: 12, up: "2.5 kg", joined: false, a1RM: [52, 53, 54, 54, 56, 57, 57, 59, 60, 61, 63, 65]),
]
struct Shape1: View {   // a lift's silhouette, traced sharp
    let icon: String; var size: CGFloat
    var body: some View { if let i = picture("lift-" + icon, 1024, ext: "png") { Image(decorative: i, scale: 1).renderingMode(.template).resizable().interpolation(.high).scaledToFit().frame(width: size, height: size) } }
}
/// The week as Coach has it: letter, what is on it, done.
let weekDays: [(String, String, [(Color, Bool)])] = [("M", "21", [(lime, true)]), ("T", "22", []), ("W", "23", [(Color(0xFF453A), true)]), ("T", "24", [(Color(0x0A84FF), true)]), ("F", "25", [(lime, true), (Color(0xBF5AF2), false)]), ("S", "26", [(Color(0xFF9F0A), false)]), ("S", "27", [(Color(0x64D2FF), false)])]

/// What goes on the bar: plates a side, biggest first.
func plates(_ kg: Double, bar: Double = 20) -> [Double] { var side = (kg - bar) / 2, out: [Double] = []; for p in [25, 20, 15, 10, 5, 2.5, 1.25] { while side >= p - 0.001 { out.append(p); side -= p } }; return out }
struct LoadedBar: View {
    let kg: Double; var bar = 20.0, height: CGFloat = 150; let steel: Color
    private func size(_ p: Double) -> (CGFloat, CGFloat, UInt32) { switch p { case 25: (1, 0.17, 0xD23A2E); case 20: (1, 0.15, 0x2F6BD8); case 15: (0.88, 0.14, 0xF0B51B); case 10: (0.74, 0.12, 0x2E9D57); case 5: (0.54, 0.09, 0xE9E9EC); case 2.5: (0.42, 0.07, 0xD23A2E); default: (0.34, 0.055, 0x9A9AA2) } }
    var body: some View {
        HStack(spacing: 0) { end.scaleEffect(x: -1); Rectangle().fill(steel).frame(height: height * 0.055); end }.frame(height: height)
    }
    private var end: some View {
        HStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 2).fill(steel).frame(width: height * 0.05, height: height * 0.2)
            ForEach(Array(plates(kg, bar: bar).enumerated()), id: \.offset) { _, p in let s = size(p); RoundedRectangle(cornerRadius: height * 0.035, style: .continuous).fill(Color(s.2)).overlay { RoundedRectangle(cornerRadius: height * 0.035, style: .continuous).strokeBorder(.black.opacity(0.18), lineWidth: 1) }.frame(width: height * s.1, height: height * s.0) }
            RoundedRectangle(cornerRadius: 1).fill(steel).frame(width: height * 0.22, height: height * 0.1)
        }
    }
}

let loop: [CLLocationCoordinate2D] = (0...160).map { i in let a = Double(i) / 160 * 2 * .pi, r = 1 + 0.1 * sin(3 * a + 0.6) + 0.05 * sin(7 * a); return .init(latitude: -33.8968 + 0.0056 * r * sin(a), longitude: 151.2345 + 0.0066 * r * cos(a)) }
struct RunMap: View {
    let color: Color; var drop = 0.0, span = 0.0165
    var body: some View {
        Map(initialPosition: .region(.init(center: .init(latitude: -33.8968 - drop, longitude: 151.2345), span: .init(latitudeDelta: span, longitudeDelta: span))), interactionModes: []) {
            MapPolyline(coordinates: loop).stroke(color, style: .init(lineWidth: 6, lineCap: .round, lineJoin: .round))
            Annotation("", coordinate: loop[0], anchor: .center) { Circle().fill(.white).frame(width: 14, height: 14).overlay { Circle().stroke(.black, lineWidth: 3.5) } }
        }.mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll)).mapControlVisibility(.hidden)
    }
}
/// The demo run: seconds a km at each 32nd of it, heart rate and height.
let paceNow: [Double] = (0..<64).map { i in let x = Double(i) / 63; return 366 - 14 * x + 9 * sin(x * 13) + 5 * sin(x * 31) }
let paceLast: [Double] = (0..<64).map { i in let x = Double(i) / 63; return 372 - 2 * x + 10 * sin(x * 11 + 1) + 5 * sin(x * 27) }
let heart: [Double] = (0..<64).map { i in let x = Double(i) / 63; return 118 + 34 * (1 - exp(-x * 7)) + 6 * x + 3 * sin(x * 24) }
let climb: [Double] = (0..<64).map { i in let x = Double(i) / 63; return 40 + 13 * sin(x * 6.3) + 8 * sin(x * 14) }
let splits: [(String, String, Int, Double)] = [("1", "6:11", 139, -3), ("2", "6:06", 148, 1), ("3", "6:01", 151, -9), ("4", "5:58", 154, -14), ("0.2", "5:52", 156, -16)]

/// A line that may run upside down (pace: faster is higher).
struct Curve: Shape {
    let v: [Double]; var lo: Double, hi: Double; var flip = false, area = false
    func path(in r: CGRect) -> Path {
        func at(_ i: Int) -> CGPoint { let k = (v[i] - lo) / (hi - lo); return CGPoint(x: r.minX + r.width * Double(i) / Double(v.count - 1), y: flip ? r.minY + r.height * k : r.maxY - r.height * k) }
        return Path { p in
            p.move(to: at(0)); for i in 1..<v.count { let a = at(i - 1), b = at(i), m = (a.x + b.x) / 2; p.addCurve(to: b, control1: CGPoint(x: m, y: a.y), control2: CGPoint(x: m, y: b.y)) }
            if area { p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath() }
        }
    }
}
