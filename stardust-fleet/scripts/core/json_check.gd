# Role: Type checks for values read back from parsed JSON save data
# Usage: if not JsonCheck.whole(v, 0): return null
# Author: YeonJu / Version : 1.0
class_name JsonCheck
extends RefCounted

# JSON parsing yields floats for every number; these helpers accept int or float.

const MAX_WHOLE := 9.0e15  # largest whole number a float keeps exactly (about 2^53)


static func is_number(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


# True for a number with no fraction in [min_v, max_v].
static func whole(v, min_v: float, max_v: float = MAX_WHOLE) -> bool:
	if not is_number(v):
		return false
	var f := float(v)
	return f == floorf(f) and f >= min_v and f <= max_v


static func text(v) -> bool:
	return typeof(v) == TYPE_STRING and not String(v).is_empty()


static func is_dict(v) -> bool:
	return typeof(v) == TYPE_DICTIONARY


static func is_array(v) -> bool:
	return typeof(v) == TYPE_ARRAY
