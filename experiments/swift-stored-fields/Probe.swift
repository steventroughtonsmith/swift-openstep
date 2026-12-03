// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import Foundation

@objc(LOSStoredProbe)
public final class LOSStoredProbe: NSObject {

	private var board: UInt32 = 0
	private var moves: Int32 = 0
	private var ticking: Bool = false
	private var time: Double = 0.0
	private var witness: NSObject? = nil

	@objc public func step() {

		board = board ^ 35
		moves = moves + 1
	}

	@objc public func moveCount() -> CInt {

		return moves
	}

	@objc public func setWitness(_ object: NSObject) {

		witness = object
	}
}
