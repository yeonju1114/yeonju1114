# Role: Loads UI text (key -> text JSON) into the TranslationServer
# Usage: Locale.install("res://data/i18n/ko.json", "ko")
# Author: YeonJu / Version : 1.0
class_name Locale
extends RefCounted

# A plain JSON file keeps text editable without the CSV import step.


# Returns the number of keys loaded (0 if the file is missing or broken).
static func install(path: String, locale: String) -> int:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Locale: cannot parse " + path)
		return 0
	var t := Translation.new()
	t.locale = locale
	for key in parsed:
		t.add_message(str(key), str(parsed[key]))
	TranslationServer.add_translation(t)
	TranslationServer.set_locale(locale)
	return parsed.size()
