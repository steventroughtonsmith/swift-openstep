// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import AppKit

// MARK: - Interface Strings

enum SWHStrings {

	static var applicationName: NSString { string("SwiftHello") }
	static var windowTitle: NSString { string("Swift on OPENSTEP") }
	static var initialGreeting: NSString { string("Hello, world!") }
	static var updatedGreeting: NSString { string("Hello from Swift on OPENSTEP!") }
	static var helloButtonTitle: NSString { string("Say Hello") }
	static var resetButtonTitle: NSString { string("Reset") }
	static var quitTitle: NSString { string("Quit") }
	static var empty: NSString { string("") }

	// MARK: - Bootstrap String Conversion

	// The bootstrap library provides StaticString; use the real NSString initializer for AppKit.
	private static func string(_ literal: StaticString) -> NSString {

		return NSString(cString: UnsafePointer<Int8>(literal.pointer))!
	}
}
