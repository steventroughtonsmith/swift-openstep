// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import Foundation

@inline(never)
private func stringCast(_ object: AnyObject) -> NSString? {

	return object as? NSString
}

@inline(never)
private func numberCast(_ object: AnyObject) -> NSNumber? {

	return object as? NSNumber
}

@inline(never)
private func objectCast(_ object: AnyObject) -> NSObject? {

	return object as? NSObject
}

@inline(never)
private func forceString(_ object: AnyObject) -> NSString {

	return object as! NSString
}

@_silgen_name("openstep_cast_tests")
public func castTests() -> Int32 {

	let literal: StaticString = "Objective-C cast"
	let text = NSString(cString: UnsafePointer<Int8>(literal.pointer))!
	let number = NSNumber(int: 17)!
	if let string = stringCast(text) {
		if string.length() != 16 { return 1 }
	}
	else { return 2 }
	if let number = numberCast(number) {
		if number.intValue() != 17 { return 3 }
	}
	else { return 4 }
	if let _ = numberCast(text) { return 5 }
	if let _ = stringCast(number) { return 6 }
	if let _ = objectCast(text) {
		if forceString(text).length() == 16 { return 0 }
	}
	return 7
}

@_silgen_name("openstep_force_wrong_cast")
public func forceWrongCast() -> Int32 {

	let number = NSNumber(int: 17)!
	return Int32(forceString(number).length())
}
