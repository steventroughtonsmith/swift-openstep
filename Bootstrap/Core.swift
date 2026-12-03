// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

// Minimal bootstrap library; not the full Swift standard library.
public typealias Void = ()

precedencegroup AssignmentPrecedence { assignment: true }

public protocol _ExpressibleByBuiltinStringLiteral {
    init(_builtinStringLiteral start: Builtin.RawPointer,
         utf8CodeUnitCount: Builtin.Word,
         isASCII: Builtin.Int1)
}

public protocol ExpressibleByStringLiteral: _ExpressibleByBuiltinStringLiteral {}

public struct StaticString: ExpressibleByStringLiteral {
    public let pointer: Builtin.RawPointer
    @_transparent public init(_builtinStringLiteral start: Builtin.RawPointer,
                utf8CodeUnitCount: Builtin.Word,
                isASCII: Builtin.Int1) {
        pointer = start
    }
}

@_silgen_name("puts")
public func puts(_ string: Builtin.RawPointer) -> Builtin.Int32

@_transparent public func print(_ string: StaticString) {
    _ = puts(string.pointer)
}


@frozen
public enum Optional<Wrapped> {
    case none
    case some(Wrapped)
}

// Compiler-required Optional failure intrinsic. A failed unwrap must trap.
@_transparent
public func _diagnoseUnexpectedNilOptional(
    _filenameStart: Builtin.RawPointer,
    _filenameLength: Builtin.Word,
    _filenameIsASCII: Builtin.Int1,
    _line: Builtin.Word,
    _isImplicitUnwrap: Builtin.Int1
) {
    Builtin.int_trap()
}
