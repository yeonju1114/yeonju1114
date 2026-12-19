# Role: Checks that the CSV translations are registered and loaded (docs/MODULE_SPECS.md section 9)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _ko(key: String) -> String:
	var t := TranslationServer.get_translation_object("ko")
	if t == null:
		return key
	return String(t.get_message(key))


func test_korean_strings_loaded() -> void:
	assert_eq(_ko("ui.build"), "건설", "ui.build")
	assert_eq(_ko("res.scrap"), "고철", "res.scrap")
	assert_eq(_ko("module.scrap_yard"), "고철장", "module name")


func test_english_fallback_loaded() -> void:
	var t := TranslationServer.get_translation_object("en")
	assert_true(t != null and String(t.get_message("ui.build")) == "Build", "en ui.build")
