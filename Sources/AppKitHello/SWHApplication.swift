// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import AppKit
import ObjectiveC

// MARK: - Application Lifetime

private var windowController: SWHWindowController? = nil

// MARK: - Entry Point

@_silgen_name("swift_appkit_main")
public func swiftAppKitMain() {

	let application = NSApplication.shared()!
	let controller = SWHWindowController()!

	windowController = controller
	controller.showWindow()

	application.run()
}
