extends GutTest

func test_glyph_for_interact_keyboard_is_e() -> void:
	var glyph: String = InputGlyphs.glyph_for("interact", 0)
	assert_eq(glyph, "E")

func test_glyph_for_interact_controller_is_a() -> void:
	var glyph: String = InputGlyphs.glyph_for("interact", 1)
	assert_eq(glyph, "A")

func test_glyph_for_unknown_action_is_question_mark() -> void:
	var glyph: String = InputGlyphs.glyph_for("not_a_real_action", 0)
	assert_eq(glyph, "?")
