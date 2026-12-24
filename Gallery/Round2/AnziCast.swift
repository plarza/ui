
import SwiftUI

enum Speaker: String, CaseIterable, Identifiable {
  case emmi = "Emmi"
  case juha = "Juha"
  case aino = "Aino"
  case sami = "Sami"
  case petri = "Petri"
  var id: Self { self }
  var english: String {
    switch self {
    case .emmi: "Maeve"
    case .aino: "Freya"
    case .juha: "Miles"
    case .petri: "Russell"
    case .sami: "Toby"
    }
  }
  func voice(_ language: String) -> String? {
    switch language {
    case "fi": rawValue
    case "en": english
    default: nil
    }
  }
  static func random(excluding previous: Self?) -> Self {
    allCases.filter { $0 != previous }.randomElement() ?? .emmi
  }
  var next: Self {
    Self.allCases[(Self.allCases.firstIndex(of: self)! + 1) % Self.allCases.count]
  }
}

struct Portrait: View {
  let person: Speaker
  var pose = Pose()
  var actor: StoryActor?
  var body: some View {
    Canvas { context, size in
      context.scaleBy(x: size.width / 192, y: size.height / 208)
      context.translateBy(x: 16, y: 16)
      Artist(context, person, pose, actor).draw()
    }.aspectRatio(192 / 208, contentMode: .fit).accessibilityHidden(true)
  }
}

private final class Artist {
  var g: GraphicsContext
  let person: Speaker
  let actor: StoryActor?
  let p: Pose
  let skin, hair, shadow, shirt: Color
  let white = Color.white, ink = Color(hex: "352D3D")
  init(_ g: GraphicsContext, _ person: Speaker, _ pose: Pose, _ actor: StoryActor?) {
    self.actor = actor
    self.g = g
    self.person = person
    self.p = pose
    let colours: (String, String, String, String)
    switch actor {
    case .nea: colours = ("FFCEA9", "483139", "C46555", "168F89")
    case .joel: colours = ("FFCA9B", "E7A449", "BC6140", "4463B8")
    case .mira: colours = ("D58A62", "3A2133", "99442D", "B7538D")
    case .lauri: colours = ("FFC397", "573138", "C96646", "2689C5")
    case .viivi: colours = ("FFBE93", "A23D30", "D6634C", "3786F8")
    case .ella: colours = ("B9734F", "30263A", "7D3C30", "FA9560")
    case .oskari: colours = ("FFD0A3", "F2A643", "D17247", "7060DE")
    case .roni: colours = ("E59C70", "442E32", "AA5044", "168F83")
    case nil:
      switch person {
      case .emmi: colours = ("FFB48A", "8D294B", "D6684B", "FF5961")
      case .juha: colours = ("AC6240", "372638", "733921", "00BB9C")
      case .aino: colours = ("FFCEA1", "FF9E21", "DD7F4C", "9960EF")
      case .sami: colours = ("EE9B64", "253354", "B65331", "179BEB")
      case .petri: colours = ("FFB782", "A64829", "DC6843", "FFB810")
      }
    }
    (skin, hair, shadow, shirt) = (
      Color(hex: colours.0), Color(hex: colours.1), Color(hex: colours.2), Color(hex: colours.3)
    )
  }
  func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
  func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Color) {
    g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h)), with: .color(c))
  }
  func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ c: Color) {
    g.fill(
      Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(c))
  }
  func shape(_ c: Color, _ make: (inout Path) -> Void) { g.fill(Path(make), with: .color(c)) }
  func layer(
    _ x: Double = 0, _ y: Double = 0, angle: Double = 0, clip: Path? = nil, _ paint: () -> Void
  ) {
    let original = g
    g.translateBy(x: x, y: y)
    g.rotate(by: .degrees(angle))
    g.translateBy(x: -x, y: -y)
    if let clip { g.clip(to: clip) }
    paint()
    g = original
  }

  func draw() {
    // Pivot under the chin, keeping the base of the bust still.
    let tilt: Double =
      switch person {
      case .emmi: -4
      case .aino: 3
      case .sami: -5
      default: 0
      }
    func head(_ paint: () -> Void) {
      layer(80, 120, angle: p.tilt + tilt) {
        g.translateBy(x: p.turn, y: -p.lift)
        paint()
      }
    }
    head { backHair() }
    let broad = person == .juha || person == .petri
    let wide: Double = broad ? 72 : 45
    let y = 129 - p.shoulders
    shape(shirt) { path in
      path.move(to: pt(80 - wide, 178))
      if broad {
        path.addQuadCurve(to: pt(50, y), control: pt(10, y))
        path.addLine(to: pt(110, y))
        path.addQuadCurve(to: pt(80 + wide, 178), control: pt(150, y))
      } else {
        path.addLine(to: pt(63, y - 12))
        path.addLine(to: pt(97, y - 12))
        path.addLine(to: pt(80 + wide, 178))
      }
    }
    if broad { box(39, y - 24, 82, 40, 9, shirt) }
    head { face() }
  }

  func backHair() {
    if let actor {
      switch actor {
      case .nea:
        shape(hair) { path in
          path.move(to: pt(15, 68))
          path.addCurve(to: pt(144, 66), control1: pt(12, -14), control2: pt(143, -14))
          path.addCurve(to: pt(152, 124), control1: pt(145, 91), control2: pt(155, 101))
          path.addCurve(to: pt(110, 155), control1: pt(150, 151), control2: pt(131, 159))
          path.addLine(to: pt(48, 155))
          path.addCurve(to: pt(6, 122), control1: pt(24, 159), control2: pt(5, 146))
          path.addCurve(to: pt(15, 68), control1: pt(6, 98), control2: pt(16, 92))
          path.closeSubpath()
        }
      case .joel:
        box(27, 22, 106, 60, 26, hair)
      case .mira:
        box(16, 12, 128, 134, 38, hair)
        oval(78, 0, 52, 48, hair)
      case .lauri:
        break
      case .viivi:
        oval(12, 4, 48, 48, hair)
        oval(100, 4, 48, 48, hair)
        box(22, 16, 116, 112, 48, hair)
      case .ella:
        box(12, 16, 136, 148, 64, hair)
        for x in [8.0, 108.0] {
          oval(x, 104, 44, 48, hair)
          oval(x - 4, 65, 52, 56, hair)
        }
      case .oskari, .roni: box(26, 23, 108, 62, 28, hair)
      }
      return
    }
    switch person {
    case .emmi:
      layer(44, 45, angle: p.follow) {
        oval(3, 17, 62, 65, hair)
      }
      box(21, 22, 117, 111, 44, hair)
    case .juha: box(25, 24, 110, 74, 24, hair)
    case .aino: box(15, 14, 130, 158, 44, hair)
    case .sami: box(27, 35, 107, 65, 24, hair)
    case .petri: box(26, 24, 108, 70, 26, hair)
    }
  }
  func face() {
    let broad = person == .juha || person == .petri
    let radius: Double =
      switch actor {
      case .nea: 44
      case .joel: 34
      case .lauri: 36
      default: person == .sami ? 42 : broad ? 18 : 25
      }
    let x: Double = broad ? 31 : 34
    let bottom = 134 + p.mouth.open * 2
    box(x, 37, 160 - 2 * x, bottom - 37, radius, skin)
    if person != .aino {
      oval(x - 12, 77, 24, 24, skin)
      oval(148 - x, 77, 24, 24, skin)
    }
    if let actor {
      switch actor {
      case .nea:
        shape(hair) { path in
          path.move(to: pt(26, 81))
          path.addCurve(to: pt(101, 42), control1: pt(39, 50), control2: pt(78, 72))
          path.addCurve(to: pt(134, 83), control1: pt(110, 59), control2: pt(126, 54))
          path.addCurve(to: pt(26, 81), control1: pt(150, -13), control2: pt(6, -11))
          path.closeSubpath()
        }
        for x in [32.0, 128.0] { oval(x - 5, 94, 10, 10, Color(hex: "FFD77D")) }
      case .joel:
        shape(hair) { path in
          path.move(to: pt(31, 74))
          path.addQuadCurve(to: pt(38, 27), control: pt(18, 42))
          path.addCurve(to: pt(136, 13), control1: pt(62, 9), control2: pt(93, 28))
          path.addCurve(to: pt(127, 38), control1: pt(138, 22), control2: pt(134, 32))
          path.addQuadCurve(to: pt(129, 74), control: pt(138, 53))
          path.addQuadCurve(to: pt(103, 52), control: pt(120, 52))
          path.addCurve(to: pt(57, 40), control1: pt(87, 52), control2: pt(69, 50))
          path.addQuadCurve(to: pt(31, 74), control: pt(38, 53))
          path.closeSubpath()
        }
      case .mira:
        layer(64, 36, angle: -18) { box(14, 14, 92, 44, 22, hair) }
        oval(98, 20, 38, 42, hair)
        for x in [20.0, 130.0] {
          g.stroke(
            Path(ellipseIn: CGRect(x: x, y: 94, width: 12, height: 16)),
            with: .color(Color(hex: "FFCC65")), lineWidth: 4)
        }
      case .lauri:
        shape(hair) { path in
          path.move(to: pt(31, 74))
          path.addCurve(to: pt(18, 25), control1: pt(21, 64), control2: pt(10, 41))
          path.addCurve(to: pt(101, 18), control1: pt(46, 30), control2: pt(74, -10))
          path.addCurve(to: pt(129, 74), control1: pt(132, 12), control2: pt(146, 46))
          path.addQuadCurve(to: pt(103, 39), control: pt(113, 57))
          path.addCurve(to: pt(38, 56), control1: pt(84, 55), control2: pt(60, 59))
          path.addQuadCurve(to: pt(31, 74), control: pt(32, 63))
          path.closeSubpath()
        }
      case .viivi:
        layer(80, 42, angle: -8) { box(24, 18, 110, 38, 19, hair) }
        oval(100, 24, 34, 44, hair)
      case .ella:
        for (x, y, d) in [
          (14.0, 33.0, 40.0), (30, 15, 46), (59, 8, 48), (88, 16, 44), (108, 36, 36),
        ] {
          oval(x, y, d, d, hair)
        }
        for x in [20.0, 128.0] { oval(x, 94, 12, 12, Color(hex: "FFCA45")) }
      case .oskari:
        layer(80, 40, angle: -12) {
          box(24, 14, 86, 46, 23, hair)
          box(78, 22, 54, 32, 16, hair)
        }
        oval(104, 31, 26, 32, hair)
      case .roni:
        box(27, 12, 106, 38, 19, hair)
        box(16, 7, 78, 40, 20, hair)
      }
    } else {
      switch person {
      case .emmi:
        shape(hair) { path in
          path.move(to: pt(22, 80))
          path.addCurve(to: pt(96, 40), control1: pt(44, 76), control2: pt(70, 56))
          path.addQuadCurve(to: pt(138, 79), control: pt(110, 66))
          path.addCurve(to: pt(22, 80), control1: pt(138, -12), control2: pt(15, -7))
        }
      case .juha:
        for (x, y, w): (Double, Double, Double) in [
          (18, 27, 39), (37, 12, 46), (65, 9, 45), (92, 16, 41), (109, 32, 32),
        ] { oval(x, y, w, w, hair) }
      case .aino:
        box(22, 25, 116, 35, 16, hair)
        box(27, 38, 30, 9, 4.5, shirt)
      case .sami:
        box(20, 9, 120, 52, 26, Color(hex: "254FCC"))
        box(15, 40, 130, 24, 12, shirt)
      case .petri:
        box(26, 14, 109, 39, 20, hair)
        box(69, 6, 68, 47, 23, hair)
        box(25, 92, 110, 52, 24, hair)
      }
    }
    layer {
      g.translateBy(x: p.turn * 0.5, y: 0)
      eyes()
      if actor == .roni {
        box(82, 76, 6, 5, 2, hair)
        for x in [44.0, 87.0] {
          g.stroke(
            Path(ellipseIn: CGRect(x: x, y: 60, width: 39, height: 39)), with: .color(hair),
            lineWidth: 4)
        }
      }
      oval(78, 89, 14, 11, shadow)
      mouth()
    }
  }
  func eyes() {
    let y: Double = person == .sami ? 83 : 79
    let w: Double =
      actor == .nea || actor == .joel ? 30 : person == .aino ? 25 : person == .juha ? 26 : 29
    let h: Double = person == .aino && actor != .nea ? 27 : person == .sami ? 30 : 34
    for side in [-1.0, 1.0] {
      let x = 85 + side * (person == .aino ? 18 : w / 2 + 0.75)
      let closed = max(p.blink, side < 0 ? p.wink : 0)
      let cy = y + side * p.curiosity * 1.75
      // Both lids converge on one curved lash. Keep the pupils behind this
      // contour so that an interrupted blink never exposes rectangular edges.
      let fold = pow(closed, 4)
      let rx = w / 2 + (10 - w / 2) * fold
      let ry = h / 2 * (1 - closed) * (person == .juha ? 0.8 + 0.2 * p.joy : 1)
      let edge = cy + 2 * fold
      let middle = cy - 4 * fold
      let inner = rx * (0.56 - 0.227 * fold)
      let outer = rx * (1 - fold / 3)
      let left = pt(x - rx, edge)
      let right = pt(x + rx, edge)
      var eye = Path()
      eye.move(to: left)
      eye.addCurve(
        to: pt(x, middle - ry), control1: pt(x - outer, edge - 4 * fold - ry * 0.56),
        control2: pt(x - inner, middle - ry))
      eye.addCurve(
        to: right, control1: pt(x + inner, middle - ry),
        control2: pt(x + outer, edge - 4 * fold - ry * 0.56))
      eye.addCurve(
        to: pt(x, middle + ry), control1: pt(x + outer, edge - 4 * fold + ry * 0.56),
        control2: pt(x + inner, middle + ry))
      eye.addCurve(
        to: left, control1: pt(x - inner, middle + ry),
        control2: pt(x - outer, edge - 4 * fold + ry * 0.56))
      eye.closeSubpath()
      if ry > 2.5 {
        layer(clip: eye) {
          g.fill(eye, with: .color(white))
          let focus = x + 3 - side * 0.75 + p.gaze
          let top = cy - 10 + p.curiosity * 2
          box(focus - 6.5, top, 13, 21, 6.5, ink)
          oval(focus - 8, top + 1, 7, 7, white)
        }
      } else {
        g.fill(eye, with: .color(ink))
      }
      if closed > 0.75 {
        g.stroke(
          eye, with: .color(ink),
          style: StrokeStyle(lineWidth: 5 * (closed - 0.75) * 4, lineCap: .round, lineJoin: .round))
      }
    }
    if person == .aino && actor != .nea {
      let offset = p.follow * 0.25
      for x: Double in [50, 86] {
        let ring = Path(ellipseIn: CGRect(x: x, y: 62 + offset, width: 34, height: 34))
        g.stroke(ring, with: .color(Color(hex: "543187")), lineWidth: 5)
      }
    }
  }

  func mouth() {
    let talk = p.mouth.open
    let rounded = p.mouth.round * talk
    let joy = p.joy
    let x = 87 + 2 * p.curiosity
    let y = person == .petri && actor == nil ? 109.0 : 105.0
    let restWidth: Double =
      actor == .lauri || actor == .joel
      ? 15 : actor == .nea ? 13 : person == .juha ? 14 : person == .aino ? 9 : 11
    let w = restWidth + joy * 5 - 3 * p.curiosity - 7 * rounded + talk * 2
    let h = 14 * talk + 12 * joy * (1 - talk)
    let bend = 10 - 5 * p.curiosity - 6 * talk
    let left = pt(x - w, y)
    let right = pt(x + w, y - (person == .sami || actor == .lauri || actor == .joel ? 4 : 1))
    let top = bend - h / 2
    let bottom = bend + h
    let mouthInk = person == .petri && actor == nil ? Color(hex: "652C24") : shadow
    // Match both curves when closed. A closed subpath gives both corners
    // the same round join even when the two endpoints coincide.
    var lips = Path()
    lips.move(to: left)
    lips.addCurve(
      to: right, control1: pt(x - w * 0.75, y + top), control2: pt(x + w * 0.75, y + top))
    lips.addCurve(
      to: left, control1: pt(x + w * 0.75, y + bottom), control2: pt(x - w * 0.75, y + bottom))
    lips.closeSubpath()
    if h > 3 {
      let visibility = min(1, (h - 3) / 3)
      g.fill(lips, with: .color(ink.opacity(visibility)))
      layer(clip: lips) {
        let floor = y + bottom * 0.75 + (right.y - y) * 0.125
        let half = min(8, w * 0.75)
        oval(
          x - half, floor - min(6, h * 0.5), 2 * half, 15, Color(hex: "FF657B").opacity(visibility))
        if joy > 0 {
          var teeth = Path()
          teeth.move(to: left)
          let edge = y + top + min(6, h * 0.5)
          teeth.addCurve(
            to: right, control1: pt(x - w * 0.75, edge), control2: pt(x + w * 0.75, edge))
          teeth.addLine(to: pt(right.x, y - 12))
          teeth.addLine(to: pt(left.x, y - 12))
          teeth.closeSubpath()
          g.fill(teeth, with: .color(white.opacity(joy * (1 - talk) * visibility)))
        }
      }
    }
    g.stroke(
      lips, with: .color(mouthInk),
      style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
  }
}

enum StoryActor: String, CaseIterable { case viivi, ella, oskari, roni, mira, lauri, nea, joel }
enum SpeechMotion { struct Mouth: Sendable { var open = 0.0, round = 0.0 } }
struct Pose { var mouth = SpeechMotion.Mouth(); var blink = 0.0, wink = 0.0, joy = 0.0, curiosity = 0.0; var turn = 0.0, tilt = 0.0, lift = 0.0, shoulders = 0.0, follow = 0.0, gaze = 0.0 }
extension Color { init(hex: String) { self.init(UInt32(hex, radix: 16) ?? 0) } }
