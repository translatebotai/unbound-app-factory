extends CanvasLayer
## Landscape Mobile Horror HUD: Touch Joystick, Swipe Look, Interact/Hide/Flashlight Buttons, Inventory, Hindi Subtitles, Jumpscare & Victory Screens.

var touch_root: Control
var joystick_base: Control
var joystick_knob: Control
var joystick_finger: int = -1
var joystick_center: Vector2 = Vector2.ZERO
var joystick_radius: float = 68.0
var look_finger: int = -1
var last_look_pos: Vector2 = Vector2.ZERO

var btn_interact: Button
var btn_flashlight: Button
var btn_crouch: Button
var crosshair: ColorRect

var top_bar: PanelContainer
var day_label: Label
var objective_label: Label
var threat_vignette: ColorRect
var hide_tint: ColorRect

var inventory_bar: HBoxContainer
var inv_slots: Array[Button] = []

var subtitle_panel: PanelContainer
var subtitle_speaker: Label
var subtitle_text: Label
var subtitle_timer: float = 0.0

var fade_overlay: ColorRect
var title_overlay: ColorRect
var jumpscare_overlay: ColorRect
var jumpscare_title: Label
var jumpscare_sub: Label
var retry_btn: Button
var victory_overlay: ColorRect
var victory_stats: Label
var play_again_btn: Button

var start_btn: Button

var player_ref: Node = null

signal game_start_requested()
signal retry_requested()
signal play_again_requested()
signal slot_selected(idx: int)

func _ready() -> void:
	layer = 10
	_build_vignettes()
	_build_touch_controls()
	_build_top_bar()
	_build_inventory_bar()
	_build_subtitle_bar()
	_build_fade_overlay()
	_build_title_screen()
	_build_jumpscare_screen()
	_build_victory_screen()

	set_gameplay_visible(false)


func bind_player(p: Node) -> void:
	player_ref = p


func _build_vignettes() -> void:
	threat_vignette = ColorRect.new()
	threat_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	threat_vignette.color = Color(0.55, 0.02, 0.02, 0.0)
	threat_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(threat_vignette)

	hide_tint = ColorRect.new()
	hide_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	hide_tint.color = Color(0.0, 0.0, 0.0, 0.42)
	hide_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide_tint.visible = false
	add_child(hide_tint)


func _build_touch_controls() -> void:
	touch_root = Control.new()
	touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(touch_root)

	# Crosshair
	crosshair = ColorRect.new()
	crosshair.color = Color(1.0, 1.0, 1.0, 0.55)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -3
	crosshair.offset_top = -3
	crosshair.offset_right = 3
	crosshair.offset_bottom = 3
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_root.add_child(crosshair)

	# Left virtual joystick ring
	joystick_base = Control.new()
	joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick_base.offset_left = 44
	joystick_base.offset_top = -204
	joystick_base.offset_right = 194
	joystick_base.offset_bottom = -54
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_root.add_child(joystick_base)

	var base_panel := Panel.new()
	base_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.08, 0.07, 0.1, 0.36)
	base_style.border_color = Color(0.85, 0.78, 0.65, 0.48)
	base_style.set_border_width_all(2)
	base_style.set_corner_radius_all(80)
	base_panel.add_theme_stylebox_override("panel", base_style)
	joystick_base.add_child(base_panel)

	joystick_knob = Control.new()
	joystick_knob.size = Vector2(58, 58)
	joystick_knob.position = Vector2(46, 46)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(joystick_knob)

	var knob_panel := Panel.new()
	knob_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	knob_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.86, 0.72, 0.48, 0.78)
	knob_style.border_color = Color(1.0, 0.92, 0.72, 0.9)
	knob_style.set_border_width_all(2)
	knob_style.set_corner_radius_all(30)
	knob_panel.add_theme_stylebox_override("panel", knob_style)
	joystick_knob.add_child(knob_panel)

	# Right-side action buttons with explicit offsets for all Android aspect ratios
	btn_interact = _make_action_button("INTERACT", Color(0.75, 0.48, 0.12, 0.9))
	btn_interact.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_interact.offset_left = -222
	btn_interact.offset_top = -208
	btn_interact.offset_right = -32
	btn_interact.offset_bottom = -148
	btn_interact.visible = false
	btn_interact.pressed.connect(func():
		if player_ref != null:
			player_ref.trigger_interact()
	)
	touch_root.add_child(btn_interact)

	btn_flashlight = _make_action_button("TORCH: ON", Color(0.18, 0.28, 0.42, 0.88))
	btn_flashlight.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_flashlight.offset_left = -156
	btn_flashlight.offset_top = -132
	btn_flashlight.offset_right = -32
	btn_flashlight.offset_bottom = -78
	btn_flashlight.pressed.connect(func():
		if player_ref != null:
			player_ref.toggle_flashlight()
	)
	touch_root.add_child(btn_flashlight)

	btn_crouch = _make_action_button("CROUCH", Color(0.24, 0.18, 0.28, 0.88))
	btn_crouch.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_crouch.offset_left = -292
	btn_crouch.offset_top = -132
	btn_crouch.offset_right = -168
	btn_crouch.offset_bottom = -78
	btn_crouch.pressed.connect(func():
		if player_ref != null:
			player_ref.toggle_crouch()
			btn_crouch.text = "STAND" if player_ref.is_crouching else "CROUCH"
	)
	touch_root.add_child(btn_crouch)


func _make_action_button(label_txt: String, col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.border_color = Color(1.0, 0.88, 0.65, 0.65)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", st)
	var st_press := st.duplicate()
	st_press.bg_color = col.lightened(0.22)
	btn.add_theme_stylebox_override("pressed", st_press)
	btn.add_theme_stylebox_override("hover", st_press)
	return btn


func _build_top_bar() -> void:
	top_bar = PanelContainer.new()
	top_bar.offset_left = 18
	top_bar.offset_top = 16
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.03, 0.06, 0.68)
	st.border_color = Color(0.75, 0.25, 0.22, 0.55)
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(10)
	top_bar.add_theme_stylebox_override("panel", st)
	add_child(top_bar)

	var v := VBoxContainer.new()
	top_bar.add_child(v)

	day_label = Label.new()
	day_label.text = "RAAT 1 / 5"
	day_label.add_theme_font_size_override("font_size", 17)
	day_label.add_theme_color_override("font_color", Color(0.96, 0.35, 0.32))
	v.add_child(day_label)

	objective_label = Label.new()
	objective_label.text = "Hathoda, Fuse aur Master Key dhoondo"
	objective_label.add_theme_font_size_override("font_size", 14)
	objective_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	v.add_child(objective_label)


func _build_inventory_bar() -> void:
	inventory_bar = HBoxContainer.new()
	inventory_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	inventory_bar.offset_left = -134
	inventory_bar.offset_top = -72
	inventory_bar.offset_right = 134
	inventory_bar.offset_bottom = -16
	inventory_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	inventory_bar.add_theme_constant_override("separation", 10)
	add_child(inventory_bar)

	inv_slots.clear()
	for i in range(3):
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(82, 54)
		slot.text = "---"
		slot.add_theme_font_size_override("font_size", 13)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.05, 0.08, 0.75)
		st.border_color = Color(0.55, 0.5, 0.44, 0.6)
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		slot.add_theme_stylebox_override("normal", st)
		var idx := i
		slot.pressed.connect(func():
			slot_selected.emit(idx)
		)
		inventory_bar.add_child(slot)
		inv_slots.append(slot)


func _build_subtitle_bar() -> void:
	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_panel.offset_left = -360
	subtitle_panel.offset_top = -170
	subtitle_panel.offset_right = 360
	subtitle_panel.offset_bottom = -88
	subtitle_panel.visible = false
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.02, 0.04, 0.84)
	st.border_color = Color(0.82, 0.65, 0.42, 0.48)
	st.set_border_width_all(1)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(10)
	subtitle_panel.add_theme_stylebox_override("panel", st)
	add_child(subtitle_panel)

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_panel.add_child(v)

	subtitle_speaker = Label.new()
	subtitle_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_speaker.add_theme_font_size_override("font_size", 13)
	subtitle_speaker.add_theme_color_override("font_color", Color(0.95, 0.35, 0.28))
	v.add_child(subtitle_speaker)

	subtitle_text = Label.new()
	subtitle_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_text.add_theme_font_size_override("font_size", 17)
	subtitle_text.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	v.add_child(subtitle_text)


func _build_fade_overlay() -> void:
	fade_overlay = ColorRect.new()
	fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_overlay)


func _build_title_screen() -> void:
	title_overlay = ColorRect.new()
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.color = Color(0.02, 0.01, 0.03, 0.88)
	add_child(title_overlay)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -300
	center.offset_top = -145
	center.offset_right = 300
	center.offset_bottom = 145
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 18)
	title_overlay.add_child(center)

	var title := Label.new()
	title.text = "SHAAPIT HAVELI 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.95, 0.16, 0.14))
	center.add_child(title)

	var tag := Label.new()
	tag.text = "शापित हवेली • Bhaag Sako Toh Bhaag Lo"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_color", Color(0.94, 0.84, 0.68))
	center.add_child(tag)

	var hint := Label.new()
	hint.text = "Left Joystick: Chalo  |  Right Swipe: Dekho  |  Headphones Lagao"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	center.add_child(hint)

	start_btn = _make_action_button("KHEL SHURU KARO", Color(0.68, 0.08, 0.08, 0.96))
	start_btn.custom_minimum_size = Vector2(280, 62)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.add_theme_font_size_override("font_size", 22)
	start_btn.pressed.connect(func():
		title_overlay.visible = false
		game_start_requested.emit()
	)
	center.add_child(start_btn)


func _build_jumpscare_screen() -> void:
	jumpscare_overlay = ColorRect.new()
	jumpscare_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	jumpscare_overlay.color = Color(0.35, 0.0, 0.0, 0.92)
	jumpscare_overlay.visible = false
	add_child(jumpscare_overlay)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -280
	center.offset_top = -120
	center.offset_right = 280
	center.offset_bottom = 120
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 18)
	jumpscare_overlay.add_child(center)

	jumpscare_title = Label.new()
	jumpscare_title.text = "PAKDE GAYE!"
	jumpscare_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jumpscare_title.add_theme_font_size_override("font_size", 50)
	jumpscare_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.9))
	center.add_child(jumpscare_title)

	jumpscare_sub = Label.new()
	jumpscare_sub.text = "Bhootni ne tumhein dhoondh liya..."
	jumpscare_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jumpscare_sub.add_theme_font_size_override("font_size", 20)
	jumpscare_sub.add_theme_color_override("font_color", Color(1.0, 0.78, 0.72))
	center.add_child(jumpscare_sub)

	retry_btn = _make_action_button("PHIR SE KOSHISH KARO", Color(0.12, 0.06, 0.06, 0.95))
	retry_btn.custom_minimum_size = Vector2(280, 58)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.pressed.connect(func():
		jumpscare_overlay.visible = false
		retry_requested.emit()
	)
	center.add_child(retry_btn)


func _build_victory_screen() -> void:
	victory_overlay = ColorRect.new()
	victory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	victory_overlay.color = Color(0.03, 0.06, 0.09, 0.92)
	victory_overlay.visible = false
	add_child(victory_overlay)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -300
	center.offset_top = -125
	center.offset_right = 300
	center.offset_bottom = 125
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 18)
	victory_overlay.add_child(center)

	var t := Label.new()
	t.text = "AZAADI! TUM BACH GAYE!"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62))
	center.add_child(t)

	victory_stats = Label.new()
	victory_stats.text = "Shaapit Haveli se successfully escape!"
	victory_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_stats.add_theme_font_size_override("font_size", 19)
	victory_stats.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	center.add_child(victory_stats)

	play_again_btn = _make_action_button("DOBARA KHELO", Color(0.14, 0.45, 0.28, 0.95))
	play_again_btn.custom_minimum_size = Vector2(260, 58)
	play_again_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_again_btn.pressed.connect(func():
		victory_overlay.visible = false
		play_again_requested.emit()
	)
	center.add_child(play_again_btn)


func _process(delta: float) -> void:
	if subtitle_timer > 0.0:
		subtitle_timer -= delta
		if subtitle_timer <= 0.0:
			subtitle_panel.visible = false


func _input(event: InputEvent) -> void:
	if player_ref == null or not touch_root.visible:
		return

	var vp_size := get_viewport().get_visible_rect().size
	var half_x := vp_size.x * 0.48

	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if pos.x < half_x and joystick_finger == -1:
				joystick_finger = event.index
				joystick_center = joystick_base.global_position + joystick_base.size * 0.5
				_update_joystick(pos)
			elif pos.x >= half_x and look_finger == -1:
				look_finger = event.index
				last_look_pos = pos
		else:
			if event.index == joystick_finger:
				joystick_finger = -1
				joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
				player_ref.touch_move_vec = Vector2.ZERO
			elif event.index == look_finger:
				look_finger = -1

	elif event is InputEventScreenDrag:
		if event.index == joystick_finger:
			_update_joystick(event.position)
		elif event.index == look_finger:
			var delta_pos: Vector2 = event.position - last_look_pos
			last_look_pos = event.position
			player_ref.touch_look_delta += delta_pos


func _update_joystick(pos: Vector2) -> void:
	var offset := pos - joystick_center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	var knob_center := joystick_base.size * 0.5 + offset
	joystick_knob.position = knob_center - joystick_knob.size * 0.5
	var norm := offset / joystick_radius
	player_ref.touch_move_vec = Vector2(norm.x, norm.y)


func set_gameplay_visible(vis: bool) -> void:
	touch_root.visible = vis
	top_bar.visible = vis
	inventory_bar.visible = vis
	if not vis:
		btn_interact.visible = false
		joystick_finger = -1
		look_finger = -1
		if player_ref != null:
			player_ref.touch_move_vec = Vector2.ZERO


func set_fade(alpha: float) -> void:
	fade_overlay.color = Color(0.0, 0.0, 0.0, clampf(alpha, 0.0, 1.0))


func show_subtitle(speaker: String, text: String, subtitle_hi: String, duration: float, is_ghost: bool) -> void:
	subtitle_speaker.text = speaker
	subtitle_speaker.add_theme_color_override("font_color", Color(1.0, 0.22, 0.22) if is_ghost else Color(0.95, 0.82, 0.45))
	subtitle_text.text = "%s\n(%s)" % [text, subtitle_hi]
	subtitle_panel.visible = true
	subtitle_timer = duration


func update_day(day: int, max_days: int) -> void:
	day_label.text = "RAAT %d / %d" % [day, max_days]


func update_objective(txt: String) -> void:
	objective_label.text = txt


func update_flashlight(is_on: bool) -> void:
	btn_flashlight.text = "TORCH: ON" if is_on else "TORCH: OFF"


func update_hidden(hidden: bool) -> void:
	hide_tint.visible = hidden
	if hidden:
		btn_interact.text = "BAHAR NIKLO"
		btn_interact.visible = true
	else:
		btn_interact.visible = false


func update_interact_prompt(show_btn: bool, text: String) -> void:
	if player_ref != null and player_ref.is_hidden:
		btn_interact.text = "BAHAR NIKLO"
		btn_interact.visible = true
		return
	btn_interact.visible = show_btn
	if show_btn:
		btn_interact.text = text


func update_inventory(items: Array[String], selected: int) -> void:
	for i in range(inv_slots.size()):
		var slot := inv_slots[i]
		if i < items.size():
			match items[i]:
				"hammer": slot.text = "HATHODA"
				"fuse": slot.text = "FUSE"
				"master_key": slot.text = "GOLD KEY"
				_: slot.text = items[i].to_upper()
		else:
			slot.text = "---"

		var st := slot.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		if i == selected and i < items.size():
			st.border_color = Color(1.0, 0.82, 0.28, 1.0)
			st.bg_color = Color(0.24, 0.18, 0.08, 0.9)
		else:
			st.border_color = Color(0.55, 0.5, 0.44, 0.6)
			st.bg_color = Color(0.06, 0.05, 0.08, 0.75)
		slot.add_theme_stylebox_override("normal", st)


func set_threat_level(level: float) -> void:
	threat_vignette.color = Color(0.65, 0.02, 0.02, clampf(level * 0.48, 0.0, 0.52))


func show_jumpscare(day: int, max_days: int) -> void:
	set_gameplay_visible(false)
	if day >= max_days:
		jumpscare_title.text = "GAME OVER!"
		jumpscare_sub.text = "Saari 5 raatein khatam... Bhootni jeet gayi."
		retry_btn.text = "NAYI SHURUAAT"
	else:
		jumpscare_title.text = "PAKDE GAYE!"
		jumpscare_sub.text = "Bhootni ne tumhein dhoondh liya! Raat %d shuru hogi." % (day + 1)
		retry_btn.text = "RAAT %d SHURU KARO" % (day + 1)
	jumpscare_overlay.visible = true


func show_victory(day: int, coins: int) -> void:
	set_gameplay_visible(false)
	victory_stats.text = "Raat %d mein Shaapit Haveli se escape!  |  Coins: %d" % [day, coins]
	victory_overlay.visible = true