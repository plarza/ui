import { expect, test } from "bun:test";
import { avatarColour } from "../web/avatar";
// The same IDs and answers as UITests.swift.
test("a person has the same colour as in the apps", () => { expect(["", "mira", "9557a8a8", "Émile"].map(avatarColour)).toMatchInlineSnapshot(`
  [
    "#4f46e5",
    "#9333ea",
    "#be185d",
    "#0369a1",
  ]
`); });
