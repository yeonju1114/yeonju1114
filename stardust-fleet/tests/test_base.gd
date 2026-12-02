# Role: Base class for test scripts (collects assertion failures)
# Usage: extend this class and add methods named test_*
# Author: YeonJu / Version : 1.0
class_name TestBase
extends RefCounted

var failures: Array[String] = []


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("assert_true failed: " + msg)


func assert_eq(actual, expected, msg: String = "") -> void:
	if actual != expected:
		failures.append("assert_eq failed: %s (actual=%s expected=%s)" % [msg, str(actual), str(expected)])


func assert_near(actual: float, expected: float, eps: float = 0.0001, msg: String = "") -> void:
	if absf(actual - expected) > eps:
		failures.append("assert_near failed: %s (actual=%s expected=%s)" % [msg, str(actual), str(expected)])
