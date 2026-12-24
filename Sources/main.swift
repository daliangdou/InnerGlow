import AppKit

let app = NSApplication.shared
let controller = InnerGlow()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
