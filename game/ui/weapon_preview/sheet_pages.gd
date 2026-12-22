class_name AshSheetPages
extends VBoxContainer
## Keeps one built weapon card per key, so switching back to a weapon only toggles visibility instead of rebuilding
## dozens of labels (the largest part of a switch). Screens queue the other cards to be built one per idle frame.

var _pages: Dictionary[String, VBoxContainer] = {}
var _queue: Array = []

func _init() -> void:
	name = "Pages"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

## The page for `key`, shown alone. A new page is filled by `fill` (called with the empty VBoxContainer).
func show_page(key: String, fill: Callable) -> VBoxContainer:
	var page := _build(key, fill)
	for other: VBoxContainer in _pages.values():
		other.visible = other == page
	return page

## Builds `key` on a later idle frame, one page per frame.
func queue_page(key: String, fill: Callable) -> void:
	_queue.append([key, fill])
	set_process(true)

func has_page(key: String) -> bool:
	return _pages.has(key)

## Frees every page and forgets the queue (the data the cards were built from changed).
func clear() -> void:
	_queue.clear()
	set_process(false)
	for page: VBoxContainer in _pages.values():
		remove_child(page)
		page.free()
	_pages.clear()

func _build(key: String, fill: Callable) -> VBoxContainer:
	if _pages.has(key):
		return _pages[key]
	var page := VBoxContainer.new()
	page.name = "Page%d" % _pages.size()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.visible = false
	add_child(page)
	_pages[key] = page
	fill.call(page)
	return page

func _process(_delta: float) -> void:
	while not _queue.is_empty():
		var next: Array = _queue.pop_front()
		if not _pages.has(next[0]):
			_build(next[0], next[1])
			return
	set_process(false)
