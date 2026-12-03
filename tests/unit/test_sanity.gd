extends GutTest

func test_add_works() -> void:
	var sanity := preload("res://scripts/core/sanity_check.gd").new()
	assert_eq(sanity.add(2, 3), 5)
	sanity.free()
