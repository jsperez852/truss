class_name TrFlags
extends RefCounted
## A set of on/off flags, each held by one or more sources: the yes/no sibling of [TrStats].
##
## A flag is on while any source holds it, so taking one source away (a status that ends, an item taken off) doesn't
## switch off what another source still holds.
## [codeblock]
## var flags := TrFlags.new()
## flags.add(&"rooted", stun_status)        # a source is an Object or a StringName, as in TrModifier
## flags.add(&"rooted", &"bear_trap")
## flags.has(&"rooted")                     # true
## flags.remove_from(stun_status)           # still true: the trap holds it
## flags.remove(&"rooted", &"bear_trap")    # false now
## flags.changed.connect(func(flag: StringName, on: bool) -> void: print(flag, " ", on))
## [/codeblock]
## Object sources are held weakly: once freed, what they held drops the next time the flag is read, or on
## [method refresh].

## Emitted when a flag switches on (its first source) or off (its last source gone).
signal changed(flag: StringName, on: bool)


class Hold:
	extends RefCounted
	var _ref: WeakRef
	var _name: StringName = &""

	func _init(source: Variant) -> void:
		if typeof(source) == TYPE_OBJECT:
			var source_object: Object = source
			_ref = weakref(source_object)
		else:
			_name = StringName(str(source))

	func is_from(source: Variant) -> bool:
		if typeof(source) == TYPE_OBJECT:
			return _ref != null and is_instance_valid(source) and _ref.get_ref() == source
		if typeof(source) == TYPE_STRING_NAME or typeof(source) == TYPE_STRING:
			return _ref == null and _name == StringName(str(source))
		return false

	func is_alive() -> bool:
		return _ref == null or _ref.get_ref() != null

	func source() -> Variant:
		return _ref.get_ref() if _ref != null else _name


var _holds: Dictionary[StringName, Array] = {}


## Holds [param flag] on for [param source] (an [Object] or a [StringName]). Holding it again from the same source
## changes nothing.
func add(flag: StringName, source: Variant) -> void:
	if not _valid_source(source, "add"):
		return
	var holds: Array = _holds.get(flag, [])
	for h: Hold in holds:
		if h.is_from(source):
			return
	var was_on: bool = has(flag)
	holds.append(Hold.new(source))
	_holds[flag] = holds
	if not was_on:
		changed.emit(flag, true)


## Lets go of [param flag] for [param source]. Returns [code]false[/code] if that source didn't hold it.
func remove(flag: StringName, source: Variant) -> bool:
	var holds: Array = _holds.get(flag, [])
	for i: int in holds.size():
		var h: Hold = holds[i]
		if h.is_from(source):
			holds.remove_at(i)
			_settle(flag)
			return true
	return false


## Lets go of every flag [param source] holds. Returns how many it let go of.
func remove_from(source: Variant) -> int:
	var removed: int = 0
	for flag: StringName in _holds.keys():
		var holds: Array = _holds[flag]
		for i: int in range(holds.size() - 1, -1, -1):
			var h: Hold = holds[i]
			if h.is_from(source):
				holds.remove_at(i)
				removed += 1
		_settle(flag)
	return removed


## Whether [param flag] is on: some living source holds it.
func has(flag: StringName) -> bool:
	_prune(flag)
	return not (_holds.get(flag, []) as Array).is_empty()


## Whether any of [param flags] is on.
func has_any(flags: Array[StringName]) -> bool:
	for flag: StringName in flags:
		if has(flag):
			return true
	return false


## The sources holding [param flag] (objects and names).
func sources(flag: StringName) -> Array:
	_prune(flag)
	var out: Array = []
	for h: Hold in _holds.get(flag, []):
		out.append(h.source())
	return out


## The flags that are on.
func flags() -> Array[StringName]:
	var out: Array[StringName] = []
	for flag: StringName in _holds.keys():
		if has(flag):
			out.append(flag)
	return out


## Switches every flag off.
func clear() -> void:
	var on: Array[StringName] = flags()
	_holds.clear()
	for flag: StringName in on:
		changed.emit(flag, false)


## Drops what freed sources held. Reading a flag does this for that flag.
func refresh() -> void:
	for flag: StringName in _holds.keys():
		_prune(flag)


func _prune(flag: StringName) -> void:
	if not _holds.has(flag):
		return
	var holds: Array = _holds[flag]
	var before: int = holds.size()
	for i: int in range(holds.size() - 1, -1, -1):
		var h: Hold = holds[i]
		if not h.is_alive():
			holds.remove_at(i)
	if holds.is_empty():
		_holds.erase(flag)
		if before > 0:
			changed.emit(flag, false)


func _settle(flag: StringName) -> void:
	if _holds.has(flag) and (_holds[flag] as Array).is_empty():
		_holds.erase(flag)
		changed.emit(flag, false)


func _valid_source(source: Variant, method: String) -> bool:
	var kind: int = typeof(source)
	if kind == TYPE_OBJECT and is_instance_valid(source):
		return true
	if (kind == TYPE_STRING_NAME or kind == TYPE_STRING) and str(source) != "":
		return true
	push_error("TrFlags.%s(): the source must be an Object or a non-empty name, got %s" % [method,
			TrContracts.describe_value(source)])
	return false


func _to_string() -> String:
	return "TrFlags(%s)" % ", ".join(flags())
