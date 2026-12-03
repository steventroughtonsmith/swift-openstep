// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

precedencegroup ComparisonPrecedence { higherThan: LogicalConjunctionPrecedence }
precedencegroup NilCoalescingPrecedence { associativity: right
	higherThan: ComparisonPrecedence }
precedencegroup CastingPrecedence { higherThan: NilCoalescingPrecedence }
precedencegroup RangeFormationPrecedence { higherThan: CastingPrecedence }
precedencegroup AdditionPrecedence { associativity: left
	higherThan: RangeFormationPrecedence }
precedencegroup MultiplicationPrecedence { associativity: left
	higherThan: AdditionPrecedence }
precedencegroup BitwiseShiftPrecedence { higherThan: MultiplicationPrecedence }

infix operator ==: ComparisonPrecedence
infix operator !=: ComparisonPrecedence
infix operator <: ComparisonPrecedence
infix operator >: ComparisonPrecedence
infix operator +: AdditionPrecedence
infix operator -: AdditionPrecedence
infix operator *: MultiplicationPrecedence
infix operator /: MultiplicationPrecedence
infix operator %: MultiplicationPrecedence
infix operator &: MultiplicationPrecedence
infix operator |: AdditionPrecedence
infix operator ^: AdditionPrecedence
infix operator <<: BitwiseShiftPrecedence
infix operator >>: BitwiseShiftPrecedence

extension Int32 {
	@_transparent public init(_rawValue: Builtin.Int32) { _value = _rawValue }
}
extension UInt32 {
	@_transparent public init(_rawValue: Builtin.Int32) { _value = _rawValue }
	@_transparent public init(_ value: Int32) { _value = value._value }
}
extension Int32 {
	@_transparent public init(_ value: UInt32) { _value = value._value }
}
extension Float {
	@_transparent public init(_rawValue: Builtin.FPIEEE32) { _value = _rawValue }
	@_transparent public init(_ value: Int32) { _value = Builtin.sitofp_Int32_FPIEEE32(value._value) }
}

@_transparent public func ==(a: Int32, b: Int32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_eq_Int32(a._value, b._value)) }

@_transparent public func !=(a: Int32, b: Int32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_ne_Int32(a._value, b._value)) }

@_transparent public func <(a: Int32, b: Int32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_slt_Int32(a._value, b._value)) }

@_transparent public func >(a: Int32, b: Int32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_sgt_Int32(a._value, b._value)) }

@_transparent public func ==(a: UInt32, b: UInt32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_eq_Int32(a._value, b._value)) }

@_transparent public func !=(a: UInt32, b: UInt32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_ne_Int32(a._value, b._value)) }

@_transparent public func <(a: UInt32, b: UInt32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_ult_Int32(a._value, b._value)) }

@_transparent public func >(a: UInt32, b: UInt32) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_ugt_Int32(a._value, b._value)) }

@_transparent public func +(a: Int32, b: Int32) -> Int32 {
	let checked: Bool = false
	let value = Builtin.sadd_with_overflow_Int32(a._value, b._value, checked._value)
	if Bool(_builtinBooleanLiteral: value.1) { Builtin.int_trap() }
	return Int32(_rawValue: value.0)
}

@_transparent public func -(a: Int32, b: Int32) -> Int32 {
	let checked: Bool = false
	let value = Builtin.ssub_with_overflow_Int32(a._value, b._value, checked._value)
	if Bool(_builtinBooleanLiteral: value.1) { Builtin.int_trap() }
	return Int32(_rawValue: value.0)
}

@_transparent public func *(a: Int32, b: Int32) -> Int32 {
	let checked: Bool = false
	let value = Builtin.smul_with_overflow_Int32(a._value, b._value, checked._value)
	if Bool(_builtinBooleanLiteral: value.1) { Builtin.int_trap() }
	return Int32(_rawValue: value.0)
}

@_transparent public func /(a: Int32, b: Int32) -> Int32 { Int32(_rawValue: Builtin.sdiv_Int32(a._value, b._value)) }

@_transparent public func %(a: Int32, b: Int32) -> Int32 { Int32(_rawValue: Builtin.srem_Int32(a._value, b._value)) }

@_transparent public func &(a: UInt32, b: UInt32) -> UInt32 { UInt32(_rawValue: Builtin.and_Int32(a._value, b._value)) }

@_transparent public func |(a: UInt32, b: UInt32) -> UInt32 { UInt32(_rawValue: Builtin.or_Int32(a._value, b._value)) }

@_transparent public func ^(a: UInt32, b: UInt32) -> UInt32 { UInt32(_rawValue: Builtin.xor_Int32(a._value, b._value)) }

@_transparent public func <<(a: UInt32, b: UInt32) -> UInt32 { if b > 31 { return 0 }; return UInt32(_rawValue: Builtin.shl_Int32(a._value, (b & 31)._value)) }

@_transparent public func >>(a: UInt32, b: UInt32) -> UInt32 { if b > 31 { return 0 }; return UInt32(_rawValue: Builtin.lshr_Int32(a._value, (b & 31)._value)) }

@_transparent public func %(a: UInt32, b: UInt32) -> UInt32 { UInt32(_rawValue: Builtin.urem_Int32(a._value, b._value)) }

@_transparent public func +(a: Float, b: Float) -> Float { Float(_rawValue: Builtin.fadd_FPIEEE32(a._value, b._value)) }

@_transparent public func -(a: Float, b: Float) -> Float { Float(_rawValue: Builtin.fsub_FPIEEE32(a._value, b._value)) }

@_transparent public func *(a: Float, b: Float) -> Float { Float(_rawValue: Builtin.fmul_FPIEEE32(a._value, b._value)) }

@_transparent public func /(a: Float, b: Float) -> Float { Float(_rawValue: Builtin.fdiv_FPIEEE32(a._value, b._value)) }

// MARK: - Boolean and Floating-Point Operations

precedencegroup TernaryPrecedence { associativity: right
	higherThan: AssignmentPrecedence }
precedencegroup LogicalDisjunctionPrecedence { associativity: left
	higherThan: TernaryPrecedence }
precedencegroup LogicalConjunctionPrecedence { associativity: left
	higherThan: LogicalDisjunctionPrecedence }
infix operator &&: LogicalConjunctionPrecedence
infix operator ||: LogicalDisjunctionPrecedence
prefix operator !

public protocol Equatable {
	static func ==(a: Self, b: Self) -> Bool
	static func !=(a: Self, b: Self) -> Bool
}
public extension Equatable {
	@_transparent static func !=(a: Self, b: Self) -> Bool { !(a == b) }
}
extension Int32: Equatable {}
extension UInt32: Equatable {}
extension Bool: Equatable {}

@_transparent public prefix func !(value: Bool) -> Bool {
	let yes: Bool = true
	return Bool(_builtinBooleanLiteral: Builtin.xor_Int1(value._value, yes._value))
}
@_transparent public func ==(a: Bool, b: Bool) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_eq_Int1(a._value, b._value)) }
@_transparent public func &&(a: Bool, b: @autoclosure () -> Bool) -> Bool { if a { return b() }; return false }
@_transparent public func ||(a: Bool, b: @autoclosure () -> Bool) -> Bool { if a { return true }; return b() }
@_transparent public func ==(a: Int8, b: Int8) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_eq_Int8(a._value, b._value)) }
@_transparent public func !=(a: Int8, b: Int8) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_ne_Int8(a._value, b._value)) }

extension Double {
	@_transparent public init(_rawValue: Builtin.FPIEEE64) { _value = _rawValue }
	@_transparent public init(_ value: Int32) { _value = Builtin.sitofp_Int32_FPIEEE64(value._value) }
	@_transparent public init(_ value: Float) { _value = Builtin.fpext_FPIEEE32_FPIEEE64(value._value) }
}
extension Float {
	@_transparent public init(_ value: Double) { _value = Builtin.fptrunc_FPIEEE64_FPIEEE32(value._value) }
}
extension Int32 {
	@_transparent public init(_ value: Double) { _value = Builtin.fptosi_FPIEEE64_Int32(value._value) }
}
@_transparent public func +(a: Double, b: Double) -> Double { Double(_rawValue: Builtin.fadd_FPIEEE64(a._value, b._value)) }
@_transparent public func -(a: Double, b: Double) -> Double { Double(_rawValue: Builtin.fsub_FPIEEE64(a._value, b._value)) }
@_transparent public func *(a: Double, b: Double) -> Double { Double(_rawValue: Builtin.fmul_FPIEEE64(a._value, b._value)) }
@_transparent public func <(a: Double, b: Double) -> Bool { Bool(_builtinBooleanLiteral: Builtin.fcmp_olt_FPIEEE64(a._value, b._value)) }

extension Int: Equatable {}
@_transparent public func ==(a: Int, b: Int) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_eq_Word(a._value, b._value)) }
@_transparent public func !=(a: Int, b: Int) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_ne_Word(a._value, b._value)) }

infix operator ~=: ComparisonPrecedence
@_transparent public func ~=<T: Equatable>(pattern: T, value: T) -> Bool { pattern == value }

@_transparent public func ==(a: UInt16, b: UInt16) -> Bool { Bool(_builtinBooleanLiteral: Builtin.cmp_eq_Int16(a._value, b._value)) }
@_transparent public func <(a: Float, b: Float) -> Bool { Bool(_builtinBooleanLiteral: Builtin.fcmp_olt_FPIEEE32(a._value, b._value)) }

// MARK: - Collection Indices and Color Components

extension UInt16 {
	@_transparent public init(_rawValue: Builtin.Int16) { _value = _rawValue }
}
@_transparent public func +(a: UInt16, b: UInt16) -> UInt16 {
	let checked: Bool = false
	let value = Builtin.uadd_with_overflow_Int16(a._value, b._value, checked._value)
	if Bool(_builtinBooleanLiteral: value.1) { Builtin.int_trap() }
	return UInt16(_rawValue: value.0)
}
@_transparent public func +(a: UInt32, b: UInt32) -> UInt32 {
	let checked: Bool = false
	let value = Builtin.uadd_with_overflow_Int32(a._value, b._value, checked._value)
	if Bool(_builtinBooleanLiteral: value.1) { Builtin.int_trap() }
	return UInt32(_rawValue: value.0)
}
@_transparent public func -(a: UInt32, b: UInt32) -> UInt32 {
	let checked: Bool = false
	let value = Builtin.usub_with_overflow_Int32(a._value, b._value, checked._value)
	if Bool(_builtinBooleanLiteral: value.1) { Builtin.int_trap() }
	return UInt32(_rawValue: value.0)
}
@_transparent public func *(a: UInt32, b: UInt32) -> UInt32 {
	let checked: Bool = false
	let value = Builtin.umul_with_overflow_Int32(a._value, b._value, checked._value)
	if Bool(_builtinBooleanLiteral: value.1) { Builtin.int_trap() }
	return UInt32(_rawValue: value.0)
}
@_transparent public func /(a: UInt32, b: UInt32) -> UInt32 { UInt32(_rawValue: Builtin.udiv_Int32(a._value, b._value)) }
@_transparent public func /(a: Double, b: Double) -> Double { Double(_rawValue: Builtin.fdiv_FPIEEE64(a._value, b._value)) }
@_transparent public func >(a: Double, b: Double) -> Bool { Bool(_builtinBooleanLiteral: Builtin.fcmp_ogt_FPIEEE64(a._value, b._value)) }
@_transparent public func ==(a: Double, b: Double) -> Bool { Bool(_builtinBooleanLiteral: Builtin.fcmp_oeq_FPIEEE64(a._value, b._value)) }
