# Role: Unit tests for Palette color sets (docs/art_design.md section 2-5)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func test_three_sets_with_16_colors() -> void:
	for set_name in ["warm_ruin", "transition", "neon"]:
		assert_eq(Palette.colors(set_name).size(), 16, set_name)


func test_known_values() -> void:
	assert_eq(Palette.colors("warm_ruin")[0], Color("#120d0b"), "warm_ruin void")
	assert_eq(Palette.colors("warm_ruin")[Palette.ACC_PROD], Color("#c06a2b"), "warm_ruin production")
	assert_eq(Palette.colors("transition")[Palette.ACC_CMD], Color("#6a62b8"), "transition command")
	assert_eq(Palette.colors("neon")[Palette.SELECT], Color("#ffffff"), "neon select")


func test_unknown_set_falls_back_to_warm_ruin() -> void:
	assert_eq(Palette.colors("nope"), Palette.colors("warm_ruin"), "fallback")


func test_role_indexes() -> void:
	assert_eq([Palette.VOID, Palette.HULL_DARK, Palette.OUTLINE, Palette.TEXT, Palette.SELECT], [0, 3, 6, 7, 15], "roles")
