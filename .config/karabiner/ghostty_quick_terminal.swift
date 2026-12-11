// Toggles Ghostty's quick terminal. Karabiner binds it to Ctrl+Space.
// Ghostty's own `global:` keybinds use an event tap, which stops receiving keys while
// any process holds Secure Input. Raw Apple Events avoid that and the ~70 ms osascript startup.
// Karabiner builds the binary next to this file on first use, and again after edits.
import AppKit

func code(_ s: String) -> FourCharCode { s.utf8.reduce(0) { $0 << 8 | FourCharCode($1) } }

let bundleID = "com.mitchellh.ghostty"
let target = NSAppleEventDescriptor(bundleIdentifier: bundleID)

func event(_ eventClass: String, _ id: String) -> NSAppleEventDescriptor {
  NSAppleEventDescriptor(
    eventClass: code(eventClass), eventID: code(id), targetDescriptor: target,
    returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
}

// `first terminal` of the application. The action is app-wide, but Ghostty requires a target terminal.
let firstTerminal = NSAppleEventDescriptor.record().coerce(toDescriptorType: code("obj "))!
firstTerminal.setDescriptor(NSAppleEventDescriptor(typeCode: code("Gtrm")), forKeyword: code("want"))
firstTerminal.setDescriptor(NSAppleEventDescriptor.null(), forKeyword: code("from"))
firstTerminal.setDescriptor(NSAppleEventDescriptor(enumCode: code("indx")), forKeyword: code("form"))
firstTerminal.setDescriptor(NSAppleEventDescriptor(int32: 1), forKeyword: code("seld"))

let wasFront = NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundleID

let perform = event("Ghst", "PfAc")
perform.setParam(NSAppleEventDescriptor(string: "toggle_quick_terminal"), forKeyword: keyDirectObject)
perform.setParam(firstTerminal, forKeyword: code("GonT"))

do {
  // Ghostty reports a failed action in the reply instead of failing the send
  let reply = try perform.sendEvent(options: [.waitForReply], timeout: 2)
  if let errorNumber = reply.paramDescriptor(forKeyword: keyErrorNumber)?.int32Value, errorNumber != 0 {
    let message = reply.paramDescriptor(forKeyword: keyErrorString)?.stringValue ?? ""
    FileHandle.standardError.write("ghostty_quick_terminal: Ghostty error \(errorNumber) \(message)\n".data(using: .utf8)!)
    // -1743: no Automation permission yet. Raw events can't show the consent prompt, osascript can.
    // Allow it once and the next press takes the fast path.
    if errorNumber == -1743 {
      let osascript = Process()
      osascript.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
      osascript.arguments = ["-e", "tell application id \"\(bundleID)\" to count windows"]
      try osascript.run()
      osascript.waitUntilExit()
    }
    exit(1)
  }
  // Opening from another app leaves the quick terminal without keyboard focus until Ghostty activates.
  // When Ghostty is already in front, the toggle is a close, and Ghostty hands focus back itself.
  if !wasFront { _ = try event("misc", "actv").sendEvent(options: [.waitForReply], timeout: 2) }
} catch {
  FileHandle.standardError.write("ghostty_quick_terminal: \(error)\n".data(using: .utf8)!)
  exit(1)
}
