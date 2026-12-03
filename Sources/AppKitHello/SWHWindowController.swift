// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import AppKit
import ObjectiveC

// MARK: - Window State

// Stored Swift instance fields are outside this bootstrap backend's current ABI support.
private var mainWindow: NSWindow? = nil
private var greetingLabel: NSTextField? = nil

@objc(SWHWindowController)
public final class SWHWindowController: NSObject {

	// MARK: - Window Lifecycle

	public func showWindow() {

		let application = NSApplication.shared()!
		let window = NSWindow(contentRect: SWHLayout.windowFrame, styleMask: SWHLayout.windowStyle, backing: SWHLayout.backingStore, defer: SWHLayout.no)!
		let content = NSView(frame: SWHLayout.contentFrame)!

		window.setContentView(content)
		window.setTitle(SWHStrings.windowTitle)

		configureMenu(for: application)
		configureGreeting(in: content)
		configureButtons(in: content)

		mainWindow = window
		window.makeKeyAndOrderFront(nil)
		application.activateIgnoringOtherApps(SWHLayout.yes)
	}

	// MARK: - Menu

	private func configureMenu(for application: NSApplication) {

		let menu = NSMenu(title: SWHStrings.applicationName)!

		_ = menu.addItem(withTitle: SWHStrings.quitTitle, action: #selector(NSApplication.terminate(_:)), keyEquivalent: SWHStrings.empty)
		application.setMainMenu(menu)
	}

	// MARK: - Layout

	private func configureGreeting(in content: NSView) {

		let label = NSTextField(frame: SWHLayout.greetingFrame)!

		label.setStringValue(SWHStrings.initialGreeting)
		label.setEditable(SWHLayout.no)
		label.setBezeled(SWHLayout.no)
		label.setBordered(SWHLayout.no)

		content.addSubview(label)
		greetingLabel = label
	}

	private func configureButtons(in content: NSView) {

		let helloButton = makeButton(title: SWHStrings.helloButtonTitle, frame: SWHLayout.helloButtonFrame, action: #selector(SWHWindowController.sayHello))
		let resetButton = makeButton(title: SWHStrings.resetButtonTitle, frame: SWHLayout.resetButtonFrame, action: #selector(SWHWindowController.reset))

		content.addSubview(helloButton)
		content.addSubview(resetButton)
	}

	private func makeButton(title: NSString, frame: NSRect, action: Selector) -> NSButton {

		let button = NSButton(frame: frame)!

		button.setTitle(title)
		button.setTarget(self)
		button.setAction(action)

		return button
	}

	// MARK: - Actions

	@objc public func sayHello() {

		greetingLabel?.setStringValue(SWHStrings.updatedGreeting)
	}

	@objc public func reset() {

		greetingLabel?.setStringValue(SWHStrings.initialGreeting)
	}
}
