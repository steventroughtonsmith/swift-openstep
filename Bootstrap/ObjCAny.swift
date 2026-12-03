// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

// Match Swift's nullable Objective-C bridge, including a boxed optional for nil.
@_transparent public func _bridgeAnyObjectToAny(_ object: AnyObject?) -> Any {
    if let object = object { return object }
    let none: AnyObject? = nil
    return none as Any
}

// The supported bridge accepts Objective-C references, including erased ones.
// Swift-native value boxing into Objective-C is deliberately not supplied.
@_transparent public func _bridgeAnythingToObjectiveC<T>(_ value: T) -> AnyObject {
    return (value as Any) as! AnyObject
}
