# Role: Unit tests for BigNum
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func test_normalize_from_float() -> void:
	var n := BigNum.from_float(1500.0)
	assert_near(n.mantissa, 1.5)
	assert_eq(n.exponent, 3)


func test_zero() -> void:
	var z := BigNum.from_float(0.0)
	assert_true(z.is_zero())
	assert_eq(z.exponent, 0)
	assert_eq(z.format(), "0")


func test_add_same_scale() -> void:
	var r := BigNum.from_float(1500.0).add(BigNum.from_float(500.0))
	assert_near(r.to_float(), 2000.0, 0.01)


func test_add_with_zero() -> void:
	var r := BigNum.from_float(0.0).add(BigNum.from_float(42.0))
	assert_near(r.to_float(), 42.0, 0.001)


func test_add_huge_difference_returns_larger() -> void:
	var big := BigNum.from_parts(1.0, 30)
	var small := BigNum.from_float(5.0)
	var r := big.add(small)
	assert_eq(r.exponent, 30)
	assert_near(r.mantissa, 1.0)


func test_mul() -> void:
	var r := BigNum.from_float(2000.0).mul(BigNum.from_float(30000.0))
	assert_eq(r.exponent, 7)
	assert_near(r.mantissa, 6.0)


func test_mul_float() -> void:
	var r := BigNum.from_float(1000.0).mul_float(1.3)
	assert_near(r.to_float(), 1300.0, 0.01)


func test_compare() -> void:
	var a := BigNum.from_float(100.0)
	var b := BigNum.from_float(2000.0)
	assert_eq(a.compare(b), -1)
	assert_eq(b.compare(a), 1)
	assert_eq(a.compare(BigNum.from_float(100.0)), 0)
	assert_true(b.gte(a))


func test_format() -> void:
	assert_eq(BigNum.from_float(1234.0).format(), "1234")
	assert_eq(BigNum.from_parts(1.5, 9).format(), "1.50e9")


func test_sub() -> void:
	assert_near(BigNum.from_float(1500.0).sub(BigNum.from_float(500.0)).to_float(), 1000.0, 0.0001, "1500-500")
	assert_true(BigNum.from_float(5.0).sub(BigNum.from_float(7.0)).is_zero(), "negative clamps to 0")
	assert_true(BigNum.from_float(5.0).sub(BigNum.from_float(5.0)).is_zero(), "equal -> 0")
	var big := BigNum.from_parts(1.5, 30)
	assert_eq(big.sub(BigNum.from_float(1.0)).compare(big), 0, "huge minus tiny")
	assert_near(BigNum.from_float(3.0).sub(BigNum.from_float(0.0)).to_float(), 3.0, 0.0001, "minus zero")


func test_format_rate() -> void:
	assert_eq(BigNum.from_float(0.0).format_rate(), "0", "zero")
	assert_eq(BigNum.from_float(0.05).format_rate(), "0.05", "small")
	assert_eq(BigNum.from_float(1.15).format_rate(), "1.1", "one decimal")
	assert_eq(BigNum.from_float(42.0).format_rate(), "42.0", "two digits")
	assert_eq(BigNum.from_float(1234.0).format_rate(), "1234", "large uses format()")
