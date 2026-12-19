extends CanvasLayer
## The bottom-band prompt + toast bus (issue #398, kills audit U1/U18:
## nine labels fought over the bottom 200 px — food and garage prompts
## shared one slot and overprinted character-interleaved). One prompt
## slot at -84 px owned by priority: the highest-priority active prompt
## wins, everything else stays dark until it retracts. One toast slot
## at -46 with entry/exit animation; toasts never queue behind prompts
## because the prompt block sits above the toast line.
##
## IDs are stable strings owned by the posting system ("food", "garage",
## "paan", "courier", "kirana"); retract exactly what you posted.

const PT_PROMPT := 18
const PT_TOAST := 20
const SLOT_PROMPT := -84.0
const SLOT_TOAST := -46.0

## Priority ladder: escape affordances beat active-job status, which
## beats browsing prompts. Only relative order matters.
const PRIO_BROWSE := 15
const PRIO_SHOP := 20
const PRIO_GARAGE := 30
const PRIO_JOB := 40
const PRIO_ESCAPE := 50

var _prompt: Label
var _toast: Label
var _entries := {}
var _prompt_id := ""
var _toast_tween: Tween
var _blink: Tween


func _ready() -> void:
	layer = 14
	# ALWAYS: the bus must keep ticking through pauses to notice them —
	# a default-mode child freezes the very frame the modal opens, so
	# prompts stayed on screen under the pause menu (proof capture
	# caught it).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _process(_delta: float) -> void:
	## Modals (map, pause, stats, credits) pause the tree — the bus
	## stands down with everything else instead of printing prompts over
	## the map panel (issue #398; audit U3's family).
	visible = not get_tree().paused


func _build() -> void:
	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prompt.offset_bottom = SLOT_PROMPT
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_prompt.add_theme_font_size_override("font_size", PT_PROMPT)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	UiStyle.outline(_prompt, 5)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	add_child(_prompt)
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast.offset_bottom = SLOT_TOAST
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_toast.add_theme_font_size_override("font_size", PT_TOAST)
	_toast.add_theme_color_override("font_color", Color(0.88, 1.0, 0.92))
	UiStyle.outline(_toast, 6)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	add_child(_toast)


## Post (or refresh) one prompt. The bus shows the highest-priority
## entry; a text change on the already-showing entry swaps in place.
func post(id: String, text: String, priority: int) -> void:
	_entries[id] = {"text": text, "priority": priority}
	_refresh()


func retract(id: String) -> void:
	if not _entries.has(id):
		return
	_entries.erase(id)
	_refresh()


func _refresh() -> void:
	var best_id := ""
	var best_prio := -1
	var best_text := ""
	for id in _entries:
		var e: Dictionary = _entries[id]
		if int(e["priority"]) > best_prio:
			best_prio = int(e["priority"])
			best_id = String(id)
			best_text = String(e["text"])
	if best_id == _prompt_id and _prompt.visible:
		_prompt.text = best_text
		return
	_prompt_id = best_id
	if best_id == "":
		_prompt.visible = false
		return
	_prompt.text = best_text
	_prompt.visible = true
	# Entry blink: a fast fade-in so a prompt swap reads as a change,
	# not a glitch.
	if _blink != null and _blink.is_valid():
		_blink.kill()
	_prompt.modulate.a = 0.0
	_blink = create_tween()
	_blink.tween_property(_prompt, "modulate:a", 1.0, 0.14)


## One toast line: fades up, holds, fades out (audit U18 — the old
## toast popped in and died mid-glitch under the prompt stack).
func say(text: String) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_interval(1.5)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.45)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


## Capture-harness hook (refs #397): pin the toast mid-life so slow
## software-GL frames land inside the hold window.
func debug_pin_toast(text: String) -> void:
	say(text)
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.visible = true
	_toast.modulate.a = 1.0
