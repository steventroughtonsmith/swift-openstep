// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import Foundation

@_silgen_name("openstep_record_deinit")
func recordDeinit()

@objc(SWHAnyWitness)
public final class SWHAnyWitness: NSObject {

	private var token: Double = 17.0

	@objc public func value() -> Int32 {

		return Int32(token)
	}

	@objc public func bridgedReference() -> Any? {

		return self
	}

	deinit {

		recordDeinit()
	}
}

@inline(never) func copied(_ value: Any) -> Any {

	return value
}

@inline(never) func optionalCopy(_ value: Any?) -> Any? {

	return value
}

@_silgen_name("openstep_any_tests")
public func anyTests() -> Int32 {

	let array = NSMutableArray()!
	let literal: StaticString = "Sample"
	let text = NSString(cString: UnsafePointer<Int8>(literal.pointer))!
	array.add(text)
	array.add(NSNumber(int: 17)!)
	if (array.object(at: 0) as! NSString).length() != 6 { return 1 }
	if let number = array.object(at: 1) as? NSNumber {
		if number.intValue() != 17 { return 2 }
	}
	else { return 3 }
	if let _ = array.object(at: 0) as? NSNumber { return 4 }
	if let _ = array.object(at: 0) as? NSObject {} else { return 5 }

	let dictionary = NSMutableDictionary()!
	dictionary.setObject(text, forKey: text)
	if let found = dictionary.object(forKey: text) as? NSString {
		if found.length() != 6 { return 6 }
	}
	else { return 7 }
	let missing: StaticString = "Missing"
	let key = NSString(cString: UnsafePointer<Int8>(missing.pointer))!
	if let _ = dictionary.object(forKey: key) as? NSString { return 8 }

	let null = copied(_bridgeAnyObjectToAny(nil))
	if let _ = null as? NSObject { return 9 }
	if let wrapped = null as? NSObject? {
		if let _ = wrapped { return 10 }
	}
	else { return 11 }

	let witness = SWHAnyWitness()!
	array.add(witness)
	let value: Any = witness
	let clone = copied(value)
	if (clone as! SWHAnyWitness).value() != 17 { return 12 }
	if let _ = clone as? NSString { return 13 }
	if (array.object(at: 2) as! SWHAnyWitness).value() != 17 { return 14 }
	let optional: Any? = clone
	if let unwrapped = optionalCopy(optional) {
		if (unwrapped as! SWHAnyWitness).value() != 17 { return 15 }
	}
	else { return 16 }
	let nested: Any = optional as Any
	let nestedClone = copied(nested)
	if (nestedClone as! SWHAnyWitness).value() != 17 { return 17 }
	array.removeAllObjects()
	return 0
}

@_silgen_name("openstep_any_wrong_cast")
public func wrongAnyCast() -> Int32 {

	let array = NSMutableArray()!
	let literal: StaticString = "Sample"
	array.add(NSString(cString: UnsafePointer<Int8>(literal.pointer))!)
	return (array.object(at: 0) as! NSNumber).intValue()
}
