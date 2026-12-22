// Uses the running Fioka like a person would, checks what's on the screen, and saves pictures.
// CI runs it: swift scripts/try-it.swift <folder>. It moves the pointer and types, so don't run it while working.
import AppKit

let folder = CommandLine.arguments.dropFirst().first ?? "build/pictures"
let screen = NSScreen.main!.frame.size
let middle = screen.height / 2
var failures = 0

func wait(_ seconds: Double) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }

func move(_ x: CGFloat, _ y: CGFloat) {
    CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: x, y: y), mouseButton: .left)!.post(tap: .cghidEventTap)
    wait(0.05)
}

func click(_ x: CGFloat, _ y: CGFloat) {
    move(x, y)
    for type in [CGEventType.leftMouseDown, .leftMouseUp] {
        CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: CGPoint(x: x, y: y), mouseButton: .left)!.post(tap: .cghidEventTap)
        wait(0.05)
    }
}

func press(_ key: CGKeyCode, _ flags: CGEventFlags = []) {
    for down in [true, false] {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down)!
        event.flags = flags
        event.post(tap: .cghidEventTap)
        wait(0.03)
    }
}

func type(_ text: String) {
    for letter in text.utf16 {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: down)!
            var letter = letter
            event.flags = [] // or it still counts the shortcut's ⌃⌥ as held down
            event.keyboardSetUnicodeString(stringLength: 1, unicodeString: &letter)
            event.post(tap: .cghidEventTap)
        }
        wait(0.04)
    }
}

func swipe(_ distance: Double) {
    let steps = 10
    for step in 0...steps + 1 {
        let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0)!
        let phase: Int64 = step == 0 ? 1 : step > steps ? 4 : 2 // began, changed, ended
        event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
        event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        event.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: step > steps ? 0 : distance / Double(steps))
        event.post(tap: .cghidEventTap)
        wait(0.02)
    }
}

@discardableResult
func picture(_ name: String) -> NSBitmapImageRep {
    let path = "\(folder)/\(name).png"
    let capture = Process()
    capture.executableURL = URL(filePath: "/usr/sbin/screencapture")
    capture.arguments = ["-x", path]
    try! capture.run()
    capture.waitUntilExit()
    return NSBitmapImageRep(data: try! Data(contentsOf: URL(filePath: path)))!
}

/// The drawer is the only pure black thing on the desktop: look just inside its right edge.
func isDrawerOpen(_ image: NSBitmapImageRep) -> Bool {
    let scale = CGFloat(image.pixelsWide) / screen.width
    let color = image.colorAt(x: Int(345 * scale), y: Int(middle * scale))!.usingColorSpace(.sRGB)!
    return color.redComponent + color.greenComponent + color.blueComponent < 0.02
}

/// CI's Mac is sometimes slow to react, so this looks again for up to 5 seconds and says when it had to wait.
func check(_ name: String, isOpen expected: Bool) {
    let start = Date()
    var isOpen = isDrawerOpen(picture(name))
    let wasLate = isOpen != expected
    while isOpen != expected, Date().timeIntervalSince(start) < 5 {
        wait(0.2)
        isOpen = isDrawerOpen(picture(name))
    }
    if isOpen != expected { failures += 1 }
    let late = wasLate && isOpen == expected ? String(format: ", %.1f s late", Date().timeIntervalSince(start)) : ""
    print("\(isOpen == expected ? "ok  " : "FAIL") \(name): drawer is \(isOpen ? "open" : "closed")\(late)")
}

let hotkey: (CGKeyCode, CGEventFlags) = (3, [.maskControl, .maskAlternate]) // ⌃⌥F

try? NSWorkspace.shared.setDesktopImageURL(URL(filePath: FileManager.default.currentDirectoryPath + "/Resources/wallpaper.png"), for: NSScreen.main!)
move(700, 300)
wait(2)

check("use-01-first-start", isOpen: true)
press(53)
wait(1)
check("use-02-escape", isOpen: false)

move(0, middle)
wait(1.2)
check("use-03-edge", isOpen: true)
move(700, 300)
wait(1.5)
check("use-04-pointer-left", isOpen: false)

press(hotkey.0, hotkey.1)
wait(1)
check("use-05-shortcut", isOpen: true)
type("good")
wait(0.6)
check("use-06-search", isOpen: true)
press(53)
wait(0.4)
check("use-07-escape-clears", isOpen: true)
press(124)
wait(0.8)
check("use-08-right-arrow", isOpen: true)
move(170, middle)
swipe(-160)
wait(0.8)
check("use-09-swipe", isOpen: true)
click(700, 300)
wait(1)
check("use-10-click-elsewhere", isOpen: false)

// Another app keeps the keyboard while the drawer opens by the edge, and gets it back after the shortcut.
let note = FileManager.default.temporaryDirectory.appending(path: "note.txt")
try! "".write(to: note, atomically: true, encoding: .utf8)
NSWorkspace.shared.open([note], withApplicationAt: URL(filePath: "/System/Applications/TextEdit.app"), configuration: NSWorkspace.OpenConfiguration()) { _, _ in }
wait(6)
type("before the drawer ")
move(0, middle)
wait(1.2)
type("during the drawer ")
check("use-11-typing-elsewhere", isOpen: true)
move(700, 700)
wait(1.5)
for word in ["after the first ", "after the second ", "after the third"] {
    press(hotkey.0, hotkey.1)
    wait(0.8)
    press(hotkey.0, hotkey.1)
    wait(1)
    type(word)
}
press(1, .maskCommand) // ⌘S
wait(1.5)
check("use-12-keyboard-returned", isOpen: false)
let written = (try? String(contentsOf: note, encoding: .utf8)) ?? ""
// TextEdit capitalizes the first letter.
let kept = written.lowercased() == "before the drawer during the drawer after the first after the second after the third"
if !kept { failures += 1 }
print("\(kept ? "ok  " : "FAIL") the other app got: \(written.debugDescription)")

print(failures == 0 ? "Everything worked" : "\(failures) didn't work")
exit(failures == 0 ? 0 : 1)
