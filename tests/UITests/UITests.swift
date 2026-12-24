@testable import AzaUI
import Foundation
import Testing

@Suite struct Parts {
    /// The same IDs and answers as avatar.test.ts.
    @Test func avatarColour() {
        #expect(["", "mira", "9557a8a8", "Émile"].map { Avatar.colour($0).hex } == ["4F46E5", "9333EA", "BE185D", "0369A1"])
        for id in 0..<64 { #expect(Avatar.colour("\(id)").contrast(Avatar.colour("\(id)").ink) >= 4.5) }
    }
    @Test func initials() { #expect(Avatar.initials("Priya Raman") == "PR" && Avatar.initials("jules") == "J" && Avatar.initials("42") == "") }
    /// Every accent the apps use, and the presets, reads as text on white and on black.
    @Test func tintReads() {
        for hex in ["A5F23C", "FF375F", "3B5BFD", "FF9F0A", "30D158", "0A84FF", "5E5CE6", "FFD60A"] {
            let c = RGBA(hex: hex)!
            #expect(c.readable(on: .white).contrast(.white) >= 4.5 && c.readable(on: .black).contrast(.black) >= 4.5, "\(hex)")
        }
        #expect(RGBA(hex: "3B5BFD")!.readable(on: .white).hex == "3B5BFD", "one that already reads isn't touched")
    }
    @Test func label() { #expect(plainLabel("Aiden’s\u{200B} Mac\n") == "Aiden’s Mac" && plainLabel("\u{200B}") == nil && plainLabel(String(repeating: "a", count: 99))?.count == 64) }

    /// What the old version kept is read, and a snapshot restores on another device.
    @Test func appearance() throws {
        let name = "test-\(UUID().uuidString)", defaults = UserDefaults(suiteName: name)!, other = UserDefaults(suiteName: name + "2")!
        defer { defaults.removePersistentDomain(forName: name); other.removePersistentDomain(forName: name + "2") }
        defaults.set("dark", forKey: "appearance"); defaults.set("30D158", forKey: "accent")
        let a = Appearance(defaults: defaults), b = Appearance(defaults: other)
        #expect(a.mode == .dark && a.accent == "30D158")
        try b.restore(a.snapshot)
        #expect(b.mode == .dark && other.string(forKey: "accent") == "30D158")
        #expect(throws: (any Error).self) { try b.restore(Data("{\"mode\":\"dark\",\"accent\":\"zz\"}".utf8)) }
    }
}
