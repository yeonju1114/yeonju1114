# Role: Big number (mantissa/exponent) for idle-game economy values
# Usage: var n := BigNum.from_float(1500.0); n = n.add(BigNum.from_float(2.0))
# Author: YeonJu / Version : 1.0
class_name BigNum
extends RefCounted

# value = mantissa * 10^exponent, normalized so 1 <= |mantissa| < 10 (or 0)
const ADD_CUTOFF_DIGITS := 15
const PLAIN_FORMAT_MAX_EXP := 6

var mantissa: float = 0.0
var exponent: int = 0


static func from_float(value: float) -> BigNum:
	var n := BigNum.new()
	n.mantissa = value
	n.exponent = 0
	n.normalize()
	return n


static func from_parts(m: float, e: int) -> BigNum:
	var n := BigNum.new()
	n.mantissa = m
	n.exponent = e
	n.normalize()
	return n


func normalize() -> void:
	if mantissa == 0.0:
		exponent = 0
		return
	var shift: int = int(floor(log(absf(mantissa)) / log(10.0)))
	if shift != 0:
		mantissa = mantissa / pow(10.0, float(shift))
		exponent += shift
	# fix rounding at the boundaries
	while absf(mantissa) >= 10.0:
		mantissa /= 10.0
		exponent += 1
	while absf(mantissa) < 1.0:
		mantissa *= 10.0
		exponent -= 1


func is_zero() -> bool:
	return mantissa == 0.0


func copy() -> BigNum:
	return BigNum.from_parts(mantissa, exponent)


func add(other: BigNum) -> BigNum:
	if is_zero():
		return other.copy()
	if other.is_zero():
		return copy()
	var diff: int = exponent - other.exponent
	if diff > ADD_CUTOFF_DIGITS:
		return copy()
	if diff < -ADD_CUTOFF_DIGITS:
		return other.copy()
	if diff >= 0:
		return BigNum.from_parts(mantissa + other.mantissa * pow(10.0, float(-diff)), exponent)
	return BigNum.from_parts(mantissa * pow(10.0, float(diff)) + other.mantissa, other.exponent)


# Clamps at 0 (resources are never negative). Differences beyond ADD_CUTOFF_DIGITS keep self.
func sub(other: BigNum) -> BigNum:
	if other.is_zero():
		return copy()
	if compare(other) <= 0:
		return BigNum.from_float(0.0)
	var diff: int = exponent - other.exponent
	if diff > ADD_CUTOFF_DIGITS:
		return copy()
	return BigNum.from_parts(mantissa - other.mantissa * pow(10.0, float(-diff)), exponent)


func mul(other: BigNum) -> BigNum:
	return BigNum.from_parts(mantissa * other.mantissa, exponent + other.exponent)


func mul_float(factor: float) -> BigNum:
	return BigNum.from_parts(mantissa * factor, exponent)


# returns -1, 0, 1 (non-negative values assumed)
func compare(other: BigNum) -> int:
	if is_zero() and other.is_zero():
		return 0
	if is_zero():
		return -1
	if other.is_zero():
		return 1
	if exponent != other.exponent:
		return 1 if exponent > other.exponent else -1
	if is_equal_approx(mantissa, other.mantissa):
		return 0
	return 1 if mantissa > other.mantissa else -1


func gte(other: BigNum) -> bool:
	return compare(other) >= 0


func to_float() -> float:
	return mantissa * pow(10.0, float(exponent))


func format() -> String:
	if is_zero():
		return "0"
	if exponent < PLAIN_FORMAT_MAX_EXP:
		return str(int(round(to_float())))
	return "%.2fe%d" % [mantissa, exponent]


# Like format(), but small values keep one decimal place (rates such as 1.2/s).
func format_rate() -> String:
	if is_zero():
		return "0"
	if exponent < 2:
		var v := to_float()
		if v < 0.1:
			return "%.2f" % v
		return "%.1f" % v
	return format()
