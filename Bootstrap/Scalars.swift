// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

public typealias AnyObject = Builtin.AnyObject

// Bootstrap scalar and bridge declarations required by the actual Clang importer.
public protocol _ExpressibleByBuiltinBooleanLiteral {
    init(_builtinBooleanLiteral value: Builtin.Int1)
}
public protocol ExpressibleByBooleanLiteral {
    associatedtype BooleanLiteralType: _ExpressibleByBuiltinBooleanLiteral
    init(booleanLiteral value: BooleanLiteralType)
}
@frozen
public struct Bool: _ExpressibleByBuiltinBooleanLiteral, ExpressibleByBooleanLiteral {
    public var _value: Builtin.Int1
    public typealias BooleanLiteralType = Bool
    @_transparent public init(_builtinBooleanLiteral value: Builtin.Int1) { _value = value }
    @_transparent public init(booleanLiteral value: Bool) { self = value }
    @_transparent public func _getBuiltinLogicValue() -> Builtin.Int1 { _value }
}
public protocol ExpressibleByNilLiteral { init(nilLiteral: ()) }
extension Optional: ExpressibleByNilLiteral {
    @_transparent public init(nilLiteral: ()) { self = .none }
}
public protocol _ObjectiveCBridgeable {
    associatedtype _ObjectiveCType: AnyObject
    func _bridgeToObjectiveC() -> _ObjectiveCType
    static func _forceBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?)
    static func _conditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?) -> Bool
    static func _unconditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType?) -> Self
}
public protocol _ExpressibleByBuiltinIntegerLiteral {
    init(_builtinIntegerLiteral value: Builtin.IntLiteral)
}
public protocol ExpressibleByIntegerLiteral {
    associatedtype IntegerLiteralType: _ExpressibleByBuiltinIntegerLiteral
    init(integerLiteral value: IntegerLiteralType)
}
public protocol _ExpressibleByBuiltinFloatLiteral {
    init(_builtinFloatLiteral value: Builtin.FPIEEE80)
}
public protocol ExpressibleByFloatLiteral {
    associatedtype FloatLiteralType: _ExpressibleByBuiltinFloatLiteral
    init(floatLiteral value: FloatLiteralType)
}
public protocol RawRepresentable {
    associatedtype RawValue
    init?(rawValue: RawValue)
    var rawValue: RawValue { get }
}

@frozen
public struct Int8: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int8
    public typealias IntegerLiteralType = Int8
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_s_checked_trunc_IntLiteral_Int8(value).0
    }
    @_transparent public init(integerLiteral value: Int8) { self = value }
}

@frozen
public struct UInt8: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int8
    public typealias IntegerLiteralType = UInt8
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_u_checked_trunc_IntLiteral_Int8(value).0
    }
    @_transparent public init(integerLiteral value: UInt8) { self = value }
}

@frozen
public struct Int16: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int16
    public typealias IntegerLiteralType = Int16
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_s_checked_trunc_IntLiteral_Int16(value).0
    }
    @_transparent public init(integerLiteral value: Int16) { self = value }
}

@frozen
public struct UInt16: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int16
    public typealias IntegerLiteralType = UInt16
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_u_checked_trunc_IntLiteral_Int16(value).0
    }
    @_transparent public init(integerLiteral value: UInt16) { self = value }
}

@frozen
public struct Int32: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int32
    public typealias IntegerLiteralType = Int32
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_s_checked_trunc_IntLiteral_Int32(value).0
    }
    @_transparent public init(integerLiteral value: Int32) { self = value }
}

@frozen
public struct UInt32: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int32
    public typealias IntegerLiteralType = UInt32
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_u_checked_trunc_IntLiteral_Int32(value).0
    }
    @_transparent public init(integerLiteral value: UInt32) { self = value }
}

@frozen
public struct Int64: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int64
    public typealias IntegerLiteralType = Int64
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_s_checked_trunc_IntLiteral_Int64(value).0
    }
    @_transparent public init(integerLiteral value: Int64) { self = value }
}

@frozen
public struct UInt64: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Int64
    public typealias IntegerLiteralType = UInt64
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_u_checked_trunc_IntLiteral_Int64(value).0
    }
    @_transparent public init(integerLiteral value: UInt64) { self = value }
}

@frozen
public struct Int: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Word
    public typealias IntegerLiteralType = Int
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_s_checked_trunc_IntLiteral_Word(value).0
    }
    @_transparent public init(integerLiteral value: Int) { self = value }
}

@frozen
public struct UInt: _ExpressibleByBuiltinIntegerLiteral, ExpressibleByIntegerLiteral {
    public var _value: Builtin.Word
    public typealias IntegerLiteralType = UInt
    @_transparent public init(_builtinIntegerLiteral value: Builtin.IntLiteral) {
        _value = Builtin.s_to_u_checked_trunc_IntLiteral_Word(value).0
    }
    @_transparent public init(integerLiteral value: UInt) { self = value }
}

@frozen
public struct Float: _ExpressibleByBuiltinFloatLiteral, ExpressibleByFloatLiteral {
    public var _value: Builtin.FPIEEE32
    public typealias FloatLiteralType = Float
    @_transparent public init(_builtinFloatLiteral value: Builtin.FPIEEE80) { _value = Builtin.fptrunc_FPIEEE80_FPIEEE32(value) }
    @_transparent public init(floatLiteral value: Float) { self = value }
}

@frozen
public struct Double: _ExpressibleByBuiltinFloatLiteral, ExpressibleByFloatLiteral {
    public var _value: Builtin.FPIEEE64
    public typealias FloatLiteralType = Double
    @_transparent public init(_builtinFloatLiteral value: Builtin.FPIEEE80) { _value = Builtin.fptrunc_FPIEEE80_FPIEEE64(value) }
    @_transparent public init(floatLiteral value: Double) { self = value }
}

public protocol _Pointer {
    associatedtype Pointee
    var _rawValue: Builtin.RawPointer { get }
    init(_ rawValue: Builtin.RawPointer)
}

@frozen public struct UnsafePointer<Pointee>: _Pointer {
    public let _rawValue: Builtin.RawPointer
    @_transparent public init(_ rawValue: Builtin.RawPointer) { _rawValue = rawValue }
    @_transparent public init(_ pointer: UnsafeMutablePointer<Pointee>) { _rawValue = pointer._rawValue }
    public var pointee: Pointee {
        @_transparent unsafeAddress { self }
    }
}
@frozen public struct UnsafeMutablePointer<Pointee>: _Pointer {
    public let _rawValue: Builtin.RawPointer
    @_transparent public init(_ rawValue: Builtin.RawPointer) { _rawValue = rawValue }
    @_transparent public init(mutating pointer: UnsafePointer<Pointee>) { _rawValue = pointer._rawValue }
    public var pointee: Pointee {
        @_transparent unsafeAddress { UnsafePointer(self) }
        @_transparent nonmutating unsafeMutableAddress { self }
    }
}

@_transparent public func _convertInOutToPointerArgument<Pointer: _Pointer>(_ rawValue: Builtin.RawPointer) -> Pointer {
    Pointer(rawValue)
}

@_transparent public func _convertPointerToPointerArgument<From: _Pointer, To: _Pointer>(_ pointer: From) -> To {
    To(pointer._rawValue)
}

@_transparent public func withUnsafeMutablePointer<Value, Result>(to value: inout Value, _ body: (UnsafeMutablePointer<Value>) -> Result) -> Result {
    body(UnsafeMutablePointer<Value>(Builtin.addressof(&value)))
}
@frozen public struct UnsafeRawPointer {
    public let _rawValue: Builtin.RawPointer
    @_transparent public init(_rawValue: Builtin.RawPointer) { self._rawValue = _rawValue }
}
@frozen public struct UnsafeMutableRawPointer {
    public let _rawValue: Builtin.RawPointer
    @_transparent public init(_rawValue: Builtin.RawPointer) { self._rawValue = _rawValue }
}
@frozen public struct AutoreleasingUnsafeMutablePointer<Pointee> {
    public let _rawValue: Builtin.RawPointer
}
@frozen public struct OpaquePointer {
    public let _rawValue: Builtin.RawPointer
    @_transparent public init(_rawValue: Builtin.RawPointer) { self._rawValue = _rawValue }
}

public typealias _MaxBuiltinFloatType = Builtin.FPIEEE80
public typealias _MaxBuiltinIntegerType = Builtin.IntLiteral
public typealias CChar = Int8
public typealias CSignedChar = Int8
public typealias CUnsignedChar = UInt8
public typealias CShort = Int16
public typealias CUnsignedShort = UInt16
public typealias CInt = Int32
public typealias CUnsignedInt = UInt32
public typealias CLong = Int32
public typealias CUnsignedLong = UInt32
public typealias CLongLong = Int64
public typealias CUnsignedLongLong = UInt64
public typealias CFloat = Float
public typealias CDouble = Double
public typealias CBool = Bool

