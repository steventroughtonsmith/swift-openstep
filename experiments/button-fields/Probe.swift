// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import AppKit
import ObjectiveC

@objc(SWHButtonProbe)
public final class SWHButtonProbe: NSButton {

	private var counter: Int32 = 17
	private var witness: NSObject? = nil

	@objc public func probeValue() -> Int32 {

		return counter
	}

	@objc public func setWitness(_ object: NSObject) {

		witness = object
	}

	@objc public func hit(_ sender: NSButton) {

		counter = counter + 1
	}
}

@_silgen_name("openstep_button_downcast")
public func buttonDowncast(_ object: NSButton) -> Int32 {

	if let button = object as? SWHButtonProbe { return button.probeValue() }
	return -1
}
