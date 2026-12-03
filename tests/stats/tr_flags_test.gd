extends GdUnitTestSuite


func test_on_while_any_source_holds_it() -> void:
	var flags := TrFlags.new()
	var stun := RefCounted.new()
	flags.add(&"rooted", stun)
	flags.add(&"rooted", &"trap")
	assert_bool(flags.has(&"rooted")).is_true()
	assert_int(flags.remove_from(stun)).is_equal(1)
	assert_bool(flags.has(&"rooted")).is_true()
	assert_bool(flags.remove(&"rooted", &"trap")).is_true()
	assert_bool(flags.has(&"rooted")).is_false()


func test_same_source_holds_once() -> void:
	var flags := TrFlags.new()
	flags.add(&"rooted", &"trap")
	flags.add(&"rooted", &"trap")
	assert_array(flags.sources(&"rooted")).has_size(1)
	assert_bool(flags.remove(&"rooted", &"trap")).is_true()
	assert_bool(flags.has(&"rooted")).is_false()


func test_remove_from_a_source_that_held_nothing() -> void:
	var flags := TrFlags.new()
	flags.add(&"rooted", &"trap")
	assert_bool(flags.remove(&"rooted", &"nobody")).is_false()
	assert_int(flags.remove_from(&"nobody")).is_equal(0)
	assert_bool(flags.has(&"rooted")).is_true()


func test_remove_from_lets_go_of_every_flag_of_the_source() -> void:
	var flags := TrFlags.new()
	var item := RefCounted.new()
	flags.add(&"no_rash", item)
	flags.add(&"no_move", item)
	flags.add(&"no_move", &"stun")
	assert_int(flags.remove_from(item)).is_equal(2)
	assert_bool(flags.has(&"no_rash")).is_false()
	assert_bool(flags.has(&"no_move")).is_true()


func test_changed_only_when_a_flag_switches() -> void:
	var flags := TrFlags.new()
	var events: Array[String] = []
	flags.changed.connect(func(flag: StringName, on: bool) -> void: events.append("%s %s" % [flag, on]))
	flags.add(&"rooted", &"a")
	flags.add(&"rooted", &"b")
	flags.remove(&"rooted", &"a")
	flags.remove(&"rooted", &"b")
	assert_array(events).is_equal(["rooted true", "rooted false"])


func test_freed_sources_let_go() -> void:
	var flags := TrFlags.new()
	var events: Array[String] = []
	flags.changed.connect(func(flag: StringName, on: bool) -> void: events.append("%s %s" % [flag, on]))
	var node := Node.new()
	flags.add(&"silenced", node)
	node.free()
	assert_bool(flags.has(&"silenced")).is_false()
	assert_array(flags.flags()).is_empty()
	assert_array(events).is_equal(["silenced true", "silenced false"])


func test_flags_has_any_and_clear() -> void:
	var flags := TrFlags.new()
	flags.add(&"a", &"x")
	flags.add(&"b", &"y")
	assert_array(flags.flags()).contains_exactly_in_any_order([&"a", &"b"])
	assert_bool(flags.has_any([&"c", &"b"])).is_true()
	assert_bool(flags.has_any([&"c"])).is_false()
	flags.clear()
	assert_array(flags.flags()).is_empty()


func test_invalid_source_is_refused() -> void:
	var flags := TrFlags.new()
	await assert_error(func() -> void: flags.add(&"a", &"")).is_push_error(
			"TrFlags.add(): the source must be an Object or a non-empty name, got StringName")
	assert_bool(flags.has(&"a")).is_false()
