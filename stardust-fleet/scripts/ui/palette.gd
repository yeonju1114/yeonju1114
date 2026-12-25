# Role: 16-color indexed palettes shared by UI and sprites (docs/art_design.md section 2-5)
# Usage: var pal := Palette.colors("warm_ruin"); pal[Palette.TEXT]
# Author: YeonJu / Version : 1.0
class_name Palette
extends RefCounted

# Same index = same role in every set, so a palette swap only changes colors.
const VOID := 0
const BG_DEEP := 1
const BG_MID := 2
const HULL_DARK := 3
const HULL_MID := 4
const HULL_LIGHT := 5
const OUTLINE := 6
const TEXT := 7
const TEXT_DIM := 8
const ACC_PROD := 9
const ACC_LIVE := 10
const ACC_CMD := 11
const GLOW := 12
const WARN := 13
const OK := 14
const SELECT := 15

const DEFAULT_SET := "warm_ruin"
const SETS := {
	"warm_ruin": ["#120d0b", "#1f1612", "#33241c", "#4a3226", "#6b4a35", "#8f6a4a", "#0a0706", "#f2e3c6",
		"#a8977c", "#c06a2b", "#7f8f4a", "#4f7a86", "#f0b04a", "#c2412d", "#9cbb5a", "#ffd77a"],
	"transition": ["#0c0d14", "#161827", "#232741", "#2f3552", "#48506e", "#6f7896", "#06070c", "#e6e8f2",
		"#8f95ad", "#d0743c", "#4f9e7e", "#6a62b8", "#f2c35a", "#d0445a", "#74c08a", "#ffe08a"],
	"neon": ["#07060f", "#0f0c22", "#1b1540", "#241d55", "#3a2f7a", "#5b4bb0", "#030208", "#f4f0ff",
		"#9a92c8", "#ff4fa3", "#3cf2c3", "#4fa8ff", "#fff36b", "#ff3b5c", "#6bff8a", "#ffffff"],
	# UI frame v3.5 (art_design.md 9): navy panels and brass trim, fixed while the ship palette swaps.
	"ui_navy": ["#070a14", "#0a0e1a", "#151c31", "#121830", "#1e2645", "#2a3560", "#6d5a2c", "#f1e6c8",
		"#8d93ab", "#c77dff", "#7fd16a", "#5aa8ff", "#f2c75c", "#ff5a4a", "#5fd08a", "#d4ac55"],
}


# Array of 16 Color; unknown set names fall back to DEFAULT_SET.
static func colors(set_name: String) -> Array:
	var hexes: Array = SETS.get(set_name, SETS[DEFAULT_SET])
	var result: Array = []
	for h in hexes:
		result.append(Color(h))
	return result
