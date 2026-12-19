## Base class for test suites: small assertion helpers.
class_name TestBase
extends RefCounted

var runner


func check(cond: bool, msg: String) -> bool:
	if not cond:
		runner.fail(msg)
	return cond


func check_eq(a, b, msg: String = "") -> bool:
	if a != b:
		runner.fail("%s expected %s, got %s" % [msg, str(b), str(a)])
		return false
	return true
