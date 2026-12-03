// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import AppKit

// MARK: - Layout Metrics

/// OPENSTEP uses NSRect and unscaled Display PostScript coordinates.
enum SWHLayout {

	static var windowX: Float { 180.0 }
	static var windowY: Float { 230.0 }
	static var windowWidth: Float { 460.0 }
	static var windowHeight: Float { 220.0 }
	static var contentOrigin: Float { 0.0 }

	static var contentInset: Float { 24.0 }
	static var greetingY: Float { 140.0 }
	static var greetingWidth: Float { 412.0 }
	static var greetingHeight: Float { 42.0 }

	static var buttonsY: Float { 58.0 }
	static var buttonWidth: Float { 190.0 }
	static var buttonHeight: Float { 40.0 }
	static var resetButtonX: Float { 238.0 }

	// MARK: - Frames

	static var windowFrame: NSRect { NSMakeRect(windowX, windowY, windowWidth, windowHeight) }
	static var contentFrame: NSRect { NSMakeRect(contentOrigin, contentOrigin, windowWidth, windowHeight) }
	static var greetingFrame: NSRect { NSMakeRect(contentInset, greetingY, greetingWidth, greetingHeight) }
	static var helloButtonFrame: NSRect { NSMakeRect(contentInset, buttonsY, buttonWidth, buttonHeight) }
	static var resetButtonFrame: NSRect { NSMakeRect(resetButtonX, buttonsY, buttonWidth, buttonHeight) }

	// MARK: - Native Configuration

	// These are the original SDK's titled + closable mask, buffered backing, and char BOOL values.
	static var windowStyle: UInt32 { 3 }
	static var backingStore: NSBackingStoreType { NSBackingStoreType(rawValue: 2) }
	static var no: CChar { 0 }
	static var yes: CChar { 1 }
}
