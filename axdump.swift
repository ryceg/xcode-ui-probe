// Prints an app's Accessibility tree: windows and, with --menus, the menu bar.
import AppKit
import ApplicationServices

func attr(_ e: AXUIElement, _ n: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil
}
func str(_ e: AXUIElement, _ n: String) -> String {
    guard let s = attr(e, n) as? String, !s.isEmpty else { return "" }
    return " \(n)=\"\(s.prefix(100).replacingOccurrences(of: "\n", with: " "))\""
}
var count = 0
func walk(_ e: AXUIElement, _ depth: Int, _ maxDepth: Int) {
    if depth > maxDepth || count >= 6000 { return }
    count += 1
    let role = attr(e, "AXRole") as? String ?? "?"
    print(String(repeating: "  ", count: depth) + role + str(e, "AXTitle") + str(e, "AXDescription")
        + str(e, "AXIdentifier") + str(e, "AXValue"))
    for c in attr(e, "AXChildren") as? [AXUIElement] ?? [] { walk(c, depth + 1, maxDepth) }
}
print("AXIsProcessTrusted=\(AXIsProcessTrusted()) ScreenCapture=\(CGPreflightScreenCaptureAccess())")
guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dt.Xcode").first else {
    print("Xcode is not running"); exit(2)
}
let ax = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetMessagingTimeout(ax, 10)
var raw: CFTypeRef?
let err = AXUIElementCopyAttributeValue(ax, "AXWindows" as CFString, &raw)
let windows = raw as? [AXUIElement] ?? []
print("AXWindows error=\(err.rawValue) windows=\(windows.count)")
for w in windows { walk(w, 0, 25) }
if CommandLine.arguments.contains("--menus"), let m = attr(ax, "AXMenuBar") { walk(m as! AXUIElement, 0, 5) }
print("elements=\(count)")
