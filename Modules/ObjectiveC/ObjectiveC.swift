// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import Swift
@_exported import ObjectiveC

@frozen public struct Selector {
    public let _rawValue: Builtin.RawPointer
}

@frozen public struct ObjCBool: ExpressibleByBooleanLiteral {
    public let _value: Builtin.Int8
    public typealias BooleanLiteralType = Bool
    @_transparent public init(booleanLiteral value: Bool) {
        _value = Builtin.zext_Int1_Int8(value._value)
    }
}
