import MapKit
import SwiftUI

private let blue = Color(red: 0.04, green: 0.52, blue: 1), work = Color(red: 0.4, green: 0.36, blue: 0.95), home = Color(red: 1, green: 0.58, blue: 0.16), gym = Color(red: 1, green: 0.22, blue: 0.4), cafe = Color(red: 0.6, green: 0.46, blue: 0.36), shop = Color(red: 0.98, green: 0.76, blue: 0.05), walk = Color(red: 0.2, green: 0.78, blue: 0.35), cycle = Color(red: 0.1, green: 0.7, blue: 0.78)
private func at(_ a: Double, _ b: Double) -> CLLocationCoordinate2D { .init(latitude: a, longitude: b) }
private let pHome = at(-33.8925, 151.2480), pCafe = at(-33.8846, 151.2262), pWork = at(-33.8662, 151.2050), pGym = at(-33.8858, 151.2110), pShop = at(-33.8795, 151.2065)

struct TimelineSketch: View {
    enum Page { case day, calendar, week, replay }
    let page: Page
    @Environment(\.colorScheme) private var scheme
    private var dark: Bool { scheme == .dark }
    @State private var camera = MapCameraPosition.region(.init(center: at(-33.8985, 151.2265), span: .init(latitudeDelta: 0.085, longitudeDelta: 0.06)))

    var body: some View {
        Map(position: $camera) {
            MapPolyline(coordinates: [pHome, at(-33.8902, 151.2440), at(-33.8890, 151.2350), pCafe]).stroke(walk, style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round))
            MapPolyline(coordinates: [pCafe, at(-33.8790, 151.2210), at(-33.8742, 151.2140), at(-33.8700, 151.2110), pWork]).stroke(work, style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round))
            MapPolyline(coordinates: [pWork, at(-33.8740, 151.2060), at(-33.8800, 151.2080), pGym]).stroke(cycle.opacity(page == .replay ? 0.35 : 1), style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round))
            MapPolyline(coordinates: [pGym, at(-33.8830, 151.2090), pShop]).stroke(walk.opacity(page == .replay ? 0.35 : 1), style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round))
            pin("Home", pHome, "house.fill", home); pin("Bluebird Café", pCafe, "cup.and.saucer.fill", cafe); pin("Work", pWork, "briefcase.fill", work); pin("Fitness First", pGym, "dumbbell.fill", gym); pin("Night Market", pShop, "cart.fill", shop)
            if page == .replay { Annotation("", coordinate: at(-33.8742, 151.2140)) { Circle().fill(blue).stroke(.white, lineWidth: 3).frame(width: 22, height: 22).shadow(radius: 3) } }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll)).mapControlVisibility(.hidden)
        // Apple's mark and Legal stand clear of the buttons.
        .safeAreaPadding(.leading, 60)
        .overlay(alignment: .topTrailing) { round("person.crop.circle", tint: blue).padding(.trailing, 16).padding(.top, 8) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                HStack(alignment: .bottom) {
                    VStack(spacing: 0) { Image(systemName: "globe.asia.australia.fill").cell(); Rectangle().fill(.separator).frame(width: 22, height: 1); Image(systemName: "flame.fill").cell() }.glassEffect(.regular.tint(ground), in: .capsule)
                    Spacer()
                    if page == .day || page == .replay { round("location.fill") } else { Label("Today", systemImage: "arrow.uturn.forward").font(.subheadline.weight(.semibold)).padding(.horizontal, 16).frame(height: 44).glassEffect(.regular.tint(ground), in: .capsule) }
                }
                .font(.body.weight(.semibold)).small().padding(.horizontal, 16)
                Group { switch page { case .day: day; case .calendar: calendar; case .week: week; case .replay: replay } }
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    /// Enough of the page's own colour that no street name reads through, and no sea or park tints it.
    private var ground: Color { Color(.systemBackground).opacity(0.8) }

    private func pin(_ name: String, _ c: CLLocationCoordinate2D, _ symbol: String, _ colour: Color) -> some MapContent {
        Annotation(name, coordinate: c) { Image(systemName: symbol).font(.system(size: 12, weight: .bold)).foregroundStyle(.white).frame(width: 28, height: 28).background(colour.gradient, in: .circle).overlay(Circle().stroke(.white, lineWidth: 2)).shadow(radius: 2) }
    }
    private func round(_ s: String, tint: Color = .primary) -> some View { Image(systemName: s).font(.body.weight(.semibold)).foregroundStyle(tint).cell().glassEffect(.regular.tint(ground).interactive(), in: .circle) }
    private func flat(_ s: String, on: Bool = false) -> some View { Image(systemName: s).font(.system(size: 15, weight: .bold)).foregroundStyle(on ? .white : .primary).frame(width: 40, height: 40).background(on ? AnyShapeStyle(blue) : AnyShapeStyle(Color(.secondarySystemFill)), in: .circle) }

    private func card(_ height: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) { Capsule().fill(Color(.tertiaryLabel)).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 8).padding(.bottom, 8); content() }
            .padding(.horizontal, 20).frame(height: height, alignment: .top).frame(maxWidth: .infinity).clipped()
            .glassEffect(.regular.tint(Color(.systemBackground).opacity(0.875)), in: .rect(cornerRadius: 36)).padding(.horizontal, 8).padding(.bottom, 8)
    }

    private func header(_ title: String, _ under: String, calendar on: Bool = false, play: Bool = true) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) { Text(title).font(.title.bold()).lineLimit(1); Text(under).font(.subheadline.weight(.medium)).foregroundStyle(.primary.opacity(0.65)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6) }
            Spacer()
            if play { flat("play.fill") }
            flat("calendar", on: on)
        }
    }

    // MARK: Day

    private var strip: some View {
        HStack(spacing: 0) {
            ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { i, d in
                VStack(spacing: 3) {
                    Text(d).font(.caption2.weight(.semibold)).foregroundStyle(.primary.opacity(0.55))
                    Text("\(21 + i)").font(.subheadline.weight(.semibold)).foregroundStyle(i == 4 ? .white : .primary.opacity(i > 4 ? 0.3 : 1)).frame(width: 32, height: 32).background(i == 4 ? blue : .clear, in: .circle)
                }
                if i < 6 { Spacer(minLength: 0) }
            }
        }
        // Seven to a row: like the system's calendar, it stops growing before they collide.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var ribbon: some View {
        VStack(spacing: 4) {
            GeometryReader { g in
                let w = g.size.width
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color(.tertiarySystemFill))
                    ForEach([(0.0, 0.3, home), (0.302, 0.02, walk), (0.324, 0.035, cafe), (0.361, 0.007, work.opacity(0.5)), (0.37, 0.304, work), (0.676, 0.008, cycle), (0.686, 0.053, gym), (0.741, 0.013, walk), (0.756, 0.03, shop)], id: \.0) { x, l, c in Rectangle().fill(c).frame(width: max(2, w * l)).offset(x: w * x) }
                }
                .clipShape(.capsule)
            }
            .frame(height: 12)
            HStack { ForEach(["00", "06", "12", "18", "24"], id: \.self) { Text($0); if $0 != "24" { Spacer() } } }.font(.caption2.weight(.medium)).monospacedDigit().foregroundStyle(.primary.opacity(0.55)).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }

    private var day: some View {
        card(436) {
            header("Today", "Fri, 25 Dec · 12.8 km · 1h 12m")
            strip.padding(.top, 16)
            ribbon.padding(.top, 14).padding(.bottom, 10)
            spine.fixedSize(horizontal: false, vertical: true)
        }
    }

    private var spine: some View {
        VStack(spacing: 0) {
            place("18:08", "cart.fill", shop, "Night Market", "Sydney", "Now", live: true)
            trip("figure.walk", walk, "Walk", "19 min · 1.3 km"); place("16:28", "dumbbell.fill", gym, "Fitness First", "3rd time this week", "1h 16m")
            trip("bicycle", cycle, "Cycle", "12 min · 3.5 km"); place("08:53", "briefcase.fill", work, "Work", "", "7h 17m")
        }
    }
    private func place(_ t: String, _ s: String, _ c: Color, _ n: String, _ under: String, _ len: String, live: Bool = false) -> some View {
        HStack(spacing: 12) {
            Text(t).font(.footnote.weight(.medium)).monospacedDigit().foregroundStyle(.primary.opacity(0.65)).lineLimit(1).minimumScaleFactor(0.5).frame(width: 40, alignment: .trailing)
            Image(systemName: s).font(.system(size: 12, weight: .bold)).foregroundStyle(.white).frame(width: 30, height: 30).background(c.gradient, in: .circle).background { if live { Circle().fill(c.opacity(0.3)).padding(-4) } }
            VStack(alignment: .leading, spacing: 0) { Text(n).font(.body.weight(.semibold)).lineLimit(1); if !under.isEmpty { Text(under).font(.footnote).foregroundStyle(.primary.opacity(0.65)).lineLimit(1) } }
            Spacer(); Text(len).font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(live ? blue : .primary)
        }
        .frame(minHeight: 46)
    }
    private func trip(_ s: String, _ c: Color, _ n: String, _ d: String) -> some View {
        HStack(spacing: 12) {
            Color.clear.frame(width: 40, height: 1); Capsule().fill(c).frame(width: 4).padding(.vertical, -2).frame(width: 30)
            HStack(spacing: 8) { Image(systemName: s).font(.system(size: s == "bicycle" ? 12 : 15)).foregroundStyle(c).frame(width: 20); Text(n).fontWeight(.medium); Text(d).foregroundStyle(.primary.opacity(0.65)) }.lineLimit(1).font(.subheadline); Spacer(minLength: 0)
        }
        .frame(minHeight: 34).fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Calendar, in the card itself

    private var calendar: some View {
        card(404) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) { Text("December").font(.title.bold()); Text("22 days · 412 km").font(.subheadline.weight(.medium)).foregroundStyle(.primary.opacity(0.65)) }
                Spacer(); flat("chevron.left"); flat("chevron.right").opacity(0.35); flat("xmark")
            }
            HStack(spacing: 8) { ForEach(["Week", "Month", "Year", "All time"], id: \.self) { Text($0).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).frame(height: 36).background(Color(.secondarySystemFill), in: .capsule) } }.padding(.vertical, 16)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { Text($1).font(.caption2.weight(.semibold)).foregroundStyle(.primary.opacity(0.55)) }
                ForEach(0..<35, id: \.self) { i in
                    let d = i; if d < 1 || d > 31 { Color.clear.frame(height: 44) } else {
                        let far = [0.2, 0.5, 0.9, 0.3, 0.6, 0.15, 0.4, 0.7, 1, 0.35][(d * 7) % 10], none = [6, 13].contains(d), future = d > 25
                        VStack(spacing: 3) {
                            Text("\(d)").font(.body.weight(d == 25 ? .bold : .medium)).foregroundStyle(d == 25 ? .white : .primary.opacity(future ? 0.3 : 1)).frame(width: 30, height: 30).background(d == 25 ? blue : .clear, in: .circle)
                            Capsule().fill(none || future ? .clear : blue.opacity(0.75)).frame(width: 4 + 22 * far, height: 4)
                        }
                        .frame(height: 44)
                    }
                }
            }
        }
    }

    // MARK: Week

    private var week: some View {
        card(470) {
            header("This week", "21–25 Dec", play: false)
            HStack(spacing: 0) { figure("Distance", "68.5", "km", "+12"); figure("Moving", "4h 30m", "", "+18m"); figure("Steps", "37,904", "", "−3k"); figure("Floors", "45", "", "−6") }.small().padding(.top, 10)
            HStack(spacing: 6) {
                VStack { ForEach(["00", "06", "12", "18", "24"], id: \.self) { Text($0).font(.caption2).monospacedDigit().foregroundStyle(.primary.opacity(0.55)); if $0 != "24" { Spacer() } } }.padding(.top, 34)
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 4) {
                        VStack(spacing: 0) { Text(["M", "Tu", "W", "Th", "F", "Sa", "Su"][i]).font(.caption2).foregroundStyle(.primary.opacity(0.55)); Text("\(21 + i)").font(.footnote.weight(.semibold)).foregroundStyle(i == 4 ? blue : .primary.opacity(i > 4 ? 0.35 : 1)) }.frame(height: 30)
                        GeometryReader { g in
                            let h = g.size.height
                            ZStack(alignment: .top) {
                                Rectangle().fill(Color(i > 4 ? .quaternarySystemFill : .tertiarySystemFill))
                                if i == 3 { Hatch().stroke(.primary.opacity(0.3), lineWidth: 1).frame(height: h * 0.22).clipped().offset(y: h * 0.57) }
                                if i < 5 { ForEach(blocks(i), id: \.0) { y, l, c in Rectangle().fill(c).frame(height: max(2, h * l)).offset(y: h * y) } }
                            }
                            .clipShape(.rect(cornerRadius: 11, style: .continuous))
                        }
                    }
                }
            }
            .small().padding(.top, 14).padding(.bottom, 20)
        }
    }
    private func blocks(_ i: Int) -> [(Double, Double, Color)] {
        switch i {
        case 1: [(0, 0.33, home), (0.335, 0.02, work.opacity(0.5)), (0.36, 0.37, work), (0.735, 0.06, gym), (0.8, 0.2, home)]
        case 3: [(0, 0.34, home), (0.345, 0.02, walk), (0.37, 0.2, work), (0.79, 0.21, home)]   // four hours nobody recorded
        case 4: [(0, 0.3, home), (0.302, 0.02, walk), (0.324, 0.035, cafe), (0.37, 0.304, work), (0.68, 0.053, gym), (0.756, 0.03, shop)]
        default: [(0, 0.34, home), (0.345, 0.015, cycle), (0.365, 0.36, work), (0.73, 0.02, walk), (0.755, 0.245, home)]
        }
    }
    private func figure(_ l: String, _ v: String, _ u: String, _ more: String?) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(l).font(.footnote.weight(.medium)).lineLimit(1).foregroundStyle(.primary.opacity(0.65))
            HStack(alignment: .firstTextBaseline, spacing: 3) { Text(v).font(.system(.title3, design: .rounded, weight: .semibold)); Text(u).font(.footnote.weight(.semibold)).foregroundStyle(.primary.opacity(0.65)) }.lineLimit(1).minimumScaleFactor(0.7)
            if let more { Text(more).font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(blue) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Replay

    private var replay: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                flat("pause.fill", on: true)
                VStack(alignment: .leading, spacing: 0) { Text("08:46").font(.system(.title2, design: .rounded, weight: .semibold)).monospacedDigit(); Text("Drive to Work · 29 km/h").font(.footnote.weight(.medium)).foregroundStyle(.primary.opacity(0.65)) }.padding(.leading, 4)
                Spacer()
                Text("1×").font(.system(.subheadline, design: .rounded, weight: .bold)).frame(width: 40, height: 40).background(Color(.secondarySystemFill), in: .circle); flat("xmark")
            }
            GeometryReader { g in
                let w = g.size.width
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color(.tertiarySystemFill))
                    ForEach([(0.0, 0.08, home), (0.082, 0.24, walk), (0.324, 0.08, cafe), (0.406, 0.12, work.opacity(0.6)), (0.528, 0.08, work), (0.61, 0.13, cycle), (0.742, 0.08, gym), (0.824, 0.13, walk), (0.956, 0.044, shop)], id: \.0) { x, l, c in Rectangle().fill(c).frame(width: w * l).offset(x: w * x) }
                }
                .clipShape(.capsule).overlay(alignment: .leading) { Capsule().fill(dark ? Color.white : .black).frame(width: 5, height: 24).padding(2).background(dark ? Color.black : .white, in: .capsule).offset(x: w * 0.46) }
            }
            .frame(height: 14)
        }
        .padding(20)
        .glassEffect(.regular.tint(Color(.systemBackground).opacity(0.875)), in: .rect(cornerRadius: 36)).padding(.horizontal, 8).padding(.bottom, 8)
    }
}

/// Hours nobody recorded.
nonisolated private struct Hatch: Shape {
    func path(in r: CGRect) -> Path { var p = Path(); var x = -r.height; while x < r.width { p.move(to: .init(x: x, y: r.height)); p.addLine(to: .init(x: x + r.height, y: 0)); x += 6 }; return p }
}
