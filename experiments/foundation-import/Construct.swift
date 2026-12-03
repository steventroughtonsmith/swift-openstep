// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import Foundation

@_silgen_name("swift_foundation_construct")
public func swiftFoundationConstruct() -> NSObject? {
    if let object = NSObject() {
        _ = object.description()
        return object
    }
    return .none
}
