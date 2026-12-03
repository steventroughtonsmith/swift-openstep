// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import AppKit

@objc(LOSViewProbe)
public final class LOSViewProbe: NSView {

	private var counter: Int32 = 7
	private var time: Double = 3.5

	@objc public func increment() {

		counter = counter + 1
	}

	@objc public func probeCount() -> CInt {

		return counter
	}

	public override func draw(_ dirtyRect: NSRect) {

		NSColor.red()!.set()
		NSRectFill(bounds())
	}
}
