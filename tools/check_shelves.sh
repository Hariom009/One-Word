#!/bin/sh
# The check for which dictionaries a build shows (Shelves.json, read by Shelves.swift):
# the release config is sound, a broken one fails closed, and the widget can show every
# shelf the app does.
#
#   sh tools/check_shelves.sh
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT=/tmp/onewordshelves
rm -rf "$OUT" && mkdir -p "$OUT"

cat > "$OUT/ShelvesCheck.swift" <<'SWIFT'
import Foundation

func check(_ condition: Bool, _ what: String) {
    guard condition else { fatalError("FAILED: \(what)") }
    print("  ok  \(what)")
}

@main
enum Check {
    static func main() {
        let args = CommandLine.arguments
        let config = URL(fileURLWithPath: args[1])
        let real = Shelves.load(config)
        // Which shelves a release shows is the release's call, so only the invariants are pinned.
        check(real.contains("words"), "the release config shows Everyday English")
        let keys = (try? JSONSerialization.jsonObject(with: Data(contentsOf: config))
                    as? [String: Any])?["shelves"] as? [String: Bool] ?? [:]
        check(keys.keys.allSatisfy { FileManager.default.fileExists(atPath: "\(args[2])/\($0).json") },
              "every shelf in the config has a bundled <id>.json")
        // WidgetDictionary mirrors the shelves by hand, and nothing else notices a missing
        // case: Follow App Settings would work while the Edit menu left the book out.
        let widget = (try? String(contentsOfFile: args[3], encoding: .utf8)) ?? ""
        let appOnly: Set = ["pets", "pictures"]
        check(real.subtracting(appOnly).allSatisfy { widget.contains(".\($0): ") },
              "every shelf on show is offered by the widget")
        let parse = { (s: String) in Shelves.parse(Data(s.utf8)) }
        check(parse(#"{"shelves":{"emotions":false,"idioms":true}}"#) == ["words", "idioms"], "false hides, true shows")
        check(parse(#"{"shelves":{"words":false}}"#).contains("words"), "Everyday English shows even when switched off")
        check(parse("not json") == ["words"], "an unreadable config shows Everyday English alone")
        check(Shelves.load(nil) == ["words"], "so does a missing one")
        check(Shelves.resolve("emotions") == "words", "a hidden pick resolves to Everyday English")
        check(Shelves.resolve("words") == "words", "the fallback resolves to itself")
        print("\nall checks passed")
    }
}
SWIFT

# -default-isolation MainActor mirrors the project's setting; Shelves has to hold up as
# nonisolated under it, because that's what the widget needs.
swiftc -O -default-isolation MainActor -o "$OUT/check" \
    "$ROOT/OneWord/Shared/Shelves.swift" "$OUT/ShelvesCheck.swift"

# The check binary has no bundle, so Shelves.visible itself reads as "Everyday English
# alone", the safe default — which is what the two resolve checks rely on.
"$OUT/check" "$ROOT/OneWord/Shared/Shelves.json" "$ROOT/OneWord/Shared" "$ROOT/OneWordWidget/WordWidget.swift"
