// Reads and drives Xcode through the Accessibility API.
//   axdrive dump [--menus]         print the tree
//   axdrive press <text> [role]    press the first match on title, description, identifier or value
//   axdrive switches-off           turn off every switch that is on
import AppKit
import ApplicationServices

func attr(_ e: AXUIElement, _ n: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil
}
func text(_ e: AXUIElement, _ n: String) -> String {
    if let s = attr(e, n) as? String { return s }
    if let i = attr(e, n) as? NSNumber { return i.stringValue }
    return ""
}
func kids(_ e: AXUIElement) -> [AXUIElement] { attr(e, "AXChildren") as? [AXUIElement] ?? [] }
let names = ["AXTitle", "AXDescription", "AXIdentifier", "AXValue"]
var count = 0
func walk(_ e: AXUIElement, _ d: Int, _ maxD: Int, _ visit: (AXUIElement, Int) -> Bool) -> Bool {
    if d > maxD || count >= 8000 { return false }
    count += 1
    if visit(e, d) { return true }
    for c in kids(e) where walk(c, d + 1, maxD, visit) { return true }
    return false
}
let args = Array(CommandLine.arguments.dropFirst())
guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dt.Xcode").first else {
    print("Xcode is not running"); exit(2)
}
let ax = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetMessagingTimeout(ax, 10)
let windows = attr(ax, "AXWindows") as? [AXUIElement] ?? []
let menu = attr(ax, "AXMenuBar").map { $0 as! AXUIElement }

func press(_ e: AXUIElement) -> Int32 {
    var acts: CFArray?
    AXUIElementCopyActionNames(e, &acts)
    let r = AXUIElementPerformAction(e, kAXPressAction as CFString).rawValue
    print("pressed \(text(e, "AXRole")) title=\(text(e, "AXTitle")) id=\(text(e, "AXIdentifier")) enabled=\(text(e, "AXEnabled")) actions=\(acts as? [String] ?? []) result=\(r)")
    return r
}

switch args.first ?? "dump" {
case "press":
    let want = args[1], role = args.count > 2 ? args[2] : nil
    for root in windows + (menu.map { [$0] } ?? []) {
        let hit = walk(root, 0, 30) { e, _ in
            if let role, text(e, "AXRole") != role { return false }
            guard names.contains(where: { text(e, $0) == want }) else { return false }
            _ = press(e); return true
        }
        if hit { exit(0) }
    }
    print("NOT FOUND: \(want)"); exit(1)
case "select":  // select the sidebar or table row that contains the text
    for w in windows {
        let hit = walk(w, 0, 30) { e, _ in
            guard text(e, "AXRole") == "AXRow" else { return false }
            guard walk(e, 0, 5, { c, _ in names.contains { text(c, $0) == args[1] } }) else { return false }
            let r = AXUIElementSetAttributeValue(e, kAXSelectedAttribute as CFString, kCFBooleanTrue).rawValue
            print("selected row \(args[1]) result=\(r)"); return true
        }
        if hit { exit(0) }
    }
    print("ROW NOT FOUND: \(args[1])"); exit(1)
case "enabled":  // exit 0 if the menu item is enabled
    var on = false
    if let menu { _ = walk(menu, 0, 8) { e, _ in
        guard text(e, "AXIdentifier") == args[1] else { return false }
        on = text(e, "AXEnabled") == "1"; return true
    } }
    exit(on ? 0 : 1)
case "switches-off":
    for w in windows {
        _ = walk(w, 0, 30) { e, _ in
            if text(e, "AXRole") == "AXCheckBox", text(e, "AXValue") == "1" { _ = press(e) }
            return false
        }
    }
default:
    print("trusted=\(AXIsProcessTrusted()) windows=\(windows.count)")
    for root in windows + (args.contains("--menus") ? (menu.map { [$0] } ?? []) : []) {
        _ = walk(root, 0, 30) { e, d in
            let a = names.map { ($0, text(e, $0)) }.filter { !$0.1.isEmpty }
                .map { "\($0.0)=\"\($0.1.prefix(120).replacingOccurrences(of: "\n", with: " "))\"" }
            print(String(repeating: "  ", count: d) + text(e, "AXRole") + " " + a.joined(separator: " "))
            return false
        }
    }
    print("elements=\(count)")
}
