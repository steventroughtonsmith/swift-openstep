// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import PointerProbe

@_silgen_name("openstep_pointer_tests")
public func pointerTests() -> Int32 {

	var value: Int32 = 17
	let result: Int32 = withUnsafeMutablePointer(to: &value) { pointer -> Int32 in
		if pointer.pointee != 17 { return -1 }
		pointer.pointee = 19
		return pointer_increment(pointer)
	}
	if result != 24 || value != 24 { return 1 }
	let published: Bool = withUnsafeMutablePointer(to: &value) { pointer -> Bool in
		var slot: UnsafeMutablePointer<Int32>? = nil
		let result = withUnsafeMutablePointer(to: &slot) { output in
			pointer_publish(pointer, output)
		}
		if result != 24 { return false }
		if let returned = slot {
			returned.pointee = 42
			return pointer.pointee == 42
		}
		return false
	}
	if !published || value != 42 { return 2 }
	return 0
}
