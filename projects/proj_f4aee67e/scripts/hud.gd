class_name AureusHUD
extends CanvasLayer

## Sleek Obsidian-and-Gold Portrait Mobile HUD (720x1280)
## Includes top Score/Coins/Best/Speed bar, Power-Up active gauges,
## responsive bottom touch control dock (Left, Right, Jump, Surge),
## live story subtitle toast from audio/voice_manifest.json,
## Title overlay, and Game Over popup with instant "PLAY AGAIN".

signal start_pressed()
signal restart_pressed()
signal left_pressed()
signal right_pressed()
signal jump_pressed()
signal surge_pressed()
signal mute_toggled(muted: bool)

var _score_val: Label
var _coin_val: Label
var _best_val: Label
var _speed_val: Label
var _mute_btn: Button

var _power_box: HBoxContainer
var _shield_bar: ProgressBar
var _magnet_bar: ProgressBar

var _subtitle_panel: PanelContainer
var _subtitle_speaker: Label
var _subtitle_text: Label
var _subtitle_timer: float = 0.0
var _voice_cues: Dictionary = {}

var _touch_dock: Control
var _surge_btn: Button
var _surge_bar: ProgressBar

var _title_overlay: Control
var _title_best_lbl: Label

var _gameover_overlay: Control
var _go_score_val: Label
var _go_coins_val: Label
var _go_dist_val: Label
var _go_best_val: Label
var _go_new_record: Label

var _flash_rect: ColorRect
var _flash_alpha: float = 0.0
var _is_muted: bool = false


func _ready() -> void:
	_load_voice_manifest()
	_build_flash_overlay()
	_build_top_hud()
	_build_subtitle_toast()
	_build_bottom_touch_dock()
	_build_title_overlay()
	_build_gameover_overlay()


func _load_voice_manifest() -> void:
	var path := "res://audio/voice_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var txt := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary and parsed.has("cues"):
		for cue in parsed["cues"]:
			if cue is Dictionary and cue.has("id"):
				_voice_cues[cue["id"]] = cue


func _make_stylebox(bg: Color, border: Color, radius: int = 16, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 8
	return sb


func _build_flash_overlay() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.35, 0.15, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)


func _build_top_hud() -> void:
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 18)
	top_margin.add_theme_constant_override("margin_right", 18)
	top_margin.add_theme_constant_override("margin_top", 26)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_margin)

	var vstack := VBoxContainer.new()
	vstack.add_theme_constant_override("separation", 10)
	vstack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(vstack)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vstack.add_child(row)

	# Score card
	var score_res := _make_stat_card("SCORE", "0", Color(0.05, 0.94, 1.0))
	row.add_child(score_res["panel"])
	_score_val = score_res["value"]

	# Coins card
	var coin_res := _make_stat_card("GOLD", "0", Color(1.0, 0.82, 0.24))
	row.add_child(coin_res["panel"])
	_coin_val = coin_res["value"]

	# Best card
	var best_res := _make_stat_card("BEST", "0", Color(1.0, 0.56, 0.24))
	row.add_child(best_res["panel"])
	_best_val = best_res["value"]

	# Compact Mute button
	_mute_btn = Button.new()
	_mute_btn.text = "SFX"
	_mute_btn.custom_minimum_size = Vector2(72, 68)
	_mute_btn.add_theme_font_size_override("font_size", 18)
	_mute_btn.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))
	_mute_btn.add_theme_stylebox_override("normal", _make_stylebox(Color(0.07, 0.06, 0.14, 0.78), Color(0.85, 0.65, 0.22, 0.72), 14, 2))
	_mute_btn.add_theme_stylebox_override("pressed", _make_stylebox(Color(0.18, 0.14, 0.26, 0.9), Color(1.0, 0.85, 0.35), 14, 2))
	_mute_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.pressed.connect(func():
		_is_muted = not _is_muted
		_mute_btn.text = "OFF" if _is_muted else "SFX"
		_mute_btn.modulate = Color(0.65, 0.65, 0.72) if _is_muted else Color.WHITE
		mute_toggled.emit(_is_muted)
	)
	row.add_child(_mute_btn)

	# Second row: speed badge + active Shield/Magnet timers
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vstack.add_child(sub_row)

	var spd_panel := PanelContainer.new()
	spd_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.06, 0.05, 0.12, 0.68), Color(0.95, 0.68, 0.2, 0.55), 12, 1))
	sub_row.add_child(spd_panel)
	_speed_val = Label.new()
	_speed_val.text = "SPD 20 m/s"
	_speed_val.add_theme_font_size_override("font_size", 16)
	_speed_val.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	spd_panel.add_child(_speed_val)

	_power_box = HBoxContainer.new()
	_power_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_power_box.add_theme_constant_override("separation", 8)
	_power_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(_power_box)

	_shield_bar = _make_power_bar(Color(0.08, 0.90, 1.0))
	_shield_bar.visible = false
	_power_box.add_child(_shield_bar)

	_magnet_bar = _make_power_bar(Color(1.0, 0.76, 0.18))
	_magnet_bar.visible = false
	_power_box.add_child(_magnet_bar)


func _make_stat_card(title: String, initial: String, accent: Color) -> Dictionary:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", _make_stylebox(Color(0.07, 0.06, 0.14, 0.78), Color(accent.r, accent.g, accent.b, 0.62), 14, 2))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(vb)

	var lbl_t := Label.new()
	lbl_t.text = title
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t.add_theme_font_size_override("font_size", 13)
	lbl_t.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.92))
	vb.add_child(lbl_t)

	var lbl_v := Label.new()
	lbl_v.text = initial
	lbl_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_v.add_theme_font_size_override("font_size", 26)
	lbl_v.add_theme_color_override("font_color", Color(0.98, 0.97, 1.0))
	vb.add_child(lbl_v)
	return {"panel": pc, "value": lbl_v}


func _make_power_bar(fill_col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.custom_minimum_size = Vector2(100, 18)
	pb.show_percentage = false
	pb.max_value = 1.0
	pb.value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.05, 0.12, 0.75)
	bg.set_corner_radius_all(8)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(8)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb


func _build_subtitle_toast() -> void:
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_subtitle_panel.offset_left = 34
	_subtitle_panel.offset_right = -34
	_subtitle_panel.offset_top = 166
	_subtitle_panel.visible = false
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.06, 0.05, 0.14, 0.80), Color(0.10, 0.90, 1.0, 0.70), 14, 2))
	add_child(_subtitle_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.add_child(vb)

	_subtitle_speaker = Label.new()
	_subtitle_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_speaker.add_theme_font_size_override("font_size", 14)
	_subtitle_speaker.add_theme_color_override("font_color", Color(0.18, 0.95, 1.0))
	vb.add_child(_subtitle_speaker)

	_subtitle_text = Label.new()
	_subtitle_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_text.add_theme_font_size_override("font_size", 18)
	_subtitle_text.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	vb.add_child(_subtitle_text)


func _build_bottom_touch_dock() -> void:
	_touch_dock = Control.new()
	_touch_dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_touch_dock.offset_top = -170
	_touch_dock.offset_bottom = -22
	_touch_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_dock.visible = false
	add_child(_touch_dock)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 18
	hbox.offset_right = -18
	hbox.add_theme_constant_override("separation", 12)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_dock.add_child(hbox)

	var b_left := _make_ctrl_button("◀", Color(0.96, 0.78, 0.28), 38)
	b_left.pressed.connect(func(): left_pressed.emit())
	hbox.add_child(b_left)

	var b_right := _make_ctrl_button("▶", Color(0.96, 0.78, 0.28), 38)
	b_right.pressed.connect(func(): right_pressed.emit())
	hbox.add_child(b_right)

	var b_jump := _make_ctrl_button("JUMP", Color(0.12, 0.94, 1.0), 24)
	b_jump.size_flags_stretch_ratio = 1.25
	b_jump.pressed.connect(func(): jump_pressed.emit())
	hbox.add_child(b_jump)

	# Magnet/Shield Surge button with charge bar underneath
	var surge_wrap := VBoxContainer.new()
	surge_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surge_wrap.size_flags_stretch_ratio = 1.25
	surge_wrap.add_theme_constant_override("separation", 6)
	hbox.add_child(surge_wrap)

	_surge_btn = _make_ctrl_button("SHIELD", Color(1.0, 0.62, 0.16), 21)
	_surge_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_surge_btn.pressed.connect(func(): surge_pressed.emit())
	surge_wrap.add_child(_surge_btn)

	_surge_bar = _make_power_bar(Color(1.0, 0.78, 0.22))
	_surge_bar.custom_minimum_size = Vector2(0, 12)
	surge_wrap.add_child(_surge_bar)


func _make_ctrl_button(label_txt: String, accent: Color, font_sz: int) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 96)
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	btn.add_theme_stylebox_override("normal", _make_stylebox(Color(0.08, 0.07, 0.16, 0.78), Color(accent.r, accent.g, accent.b, 0.85), 22, 3))
	btn.add_theme_stylebox_override("hover", _make_stylebox(Color(0.14, 0.12, 0.24, 0.88), accent, 22, 3))
	btn.add_theme_stylebox_override("pressed", _make_stylebox(Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.92), Color.WHITE, 22, 4))
	return btn


func _build_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_title_overlay)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -300
	vbox.offset_right = 300
	vbox.offset_top = -340
	vbox.offset_bottom = 380
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	_title_overlay.add_child(vbox)

	var badge := Label.new()
	badge.text = "SOLAR GUARDIAN PROTOCOL"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 18)
	badge.add_theme_color_override("font_color", Color(0.18, 0.96, 1.0))
	vbox.add_child(badge)

	var title := Label.new()
	title.text = "AUREUS\nRUNNER 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	title.add_theme_color_override("font_shadow_color", Color(0.08, 0.04, 0.14, 0.92))
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_constant_override("shadow_outline_size", 8)
	vbox.add_child(title)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 180)
	vbox.add_child(spacer)

	_title_best_lbl = Label.new()
	_title_best_lbl.text = "HIGH SCORE: 0"
	_title_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_best_lbl.add_theme_font_size_override("font_size", 24)
	_title_best_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	vbox.add_child(_title_best_lbl)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(300, 92)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.focus_mode = Control.FOCUS_NONE
	play_btn.add_theme_font_size_override("font_size", 36)
	play_btn.add_theme_color_override("font_color", Color(0.10, 0.07, 0.04))
	play_btn.add_theme_stylebox_override("normal", _make_stylebox(Color(1.0, 0.80, 0.24), Color(1.0, 0.96, 0.72), 28, 4))
	play_btn.add_theme_stylebox_override("hover", _make_stylebox(Color(1.0, 0.88, 0.42), Color.WHITE, 28, 4))
	play_btn.add_theme_stylebox_override("pressed", _make_stylebox(Color(0.92, 0.66, 0.14), Color.WHITE, 28, 4))
	play_btn.pressed.connect(func(): start_pressed.emit())
	vbox.add_child(play_btn)

	var hint := Label.new()
	hint.text = "SWIPE OR TAP BUTTONS  •  JUMP & DODGE"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0, 0.85))
	vbox.add_child(hint)


func _build_gameover_overlay() -> void:
	_gameover_overlay = Control.new()
	_gameover_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.visible = false
	_gameover_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_gameover_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.62)
	_gameover_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -290
	card.offset_right = 290
	card.offset_top = -310
	card.offset_bottom = 310
	card.add_theme_stylebox_override("panel", _make_stylebox(Color(0.08, 0.06, 0.16, 0.94), Color(1.0, 0.72, 0.22, 0.90), 28, 4))
	_gameover_overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	card.add_child(vb)

	var header := Label.new()
	header.text = "RUN COMPLETE"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 42)
	header.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	vb.add_child(header)

	_go_new_record = Label.new()
	_go_new_record.text = "★ NEW HIGH SCORE ★"
	_go_new_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_new_record.add_theme_font_size_override("font_size", 22)
	_go_new_record.add_theme_color_override("font_color", Color(0.18, 0.96, 1.0))
	_go_new_record.visible = false
	vb.add_child(_go_new_record)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 14)
	vb.add_child(grid)

	_go_score_val = _add_go_row(grid, "SCORE", "0", Color(0.18, 0.95, 1.0))
	_go_coins_val = _add_go_row(grid, "GOLD COLLECTED", "0", Color(1.0, 0.84, 0.26))
	_go_dist_val = _add_go_row(grid, "DISTANCE", "0 m", Color(0.92, 0.92, 0.98))
	_go_best_val = _add_go_row(grid, "BEST SCORE", "0", Color(1.0, 0.56, 0.24))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	vb.add_child(spacer)

	var retry_btn := Button.new()
	retry_btn.text = "PLAY AGAIN"
	retry_btn.custom_minimum_size = Vector2(360, 88)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.focus_mode = Control.FOCUS_NONE
	retry_btn.add_theme_font_size_override("font_size", 32)
	retry_btn.add_theme_color_override("font_color", Color(0.10, 0.06, 0.02))
	retry_btn.add_theme_stylebox_override("normal", _make_stylebox(Color(1.0, 0.80, 0.22), Color(1.0, 0.95, 0.72), 24, 4))
	retry_btn.add_theme_stylebox_override("hover", _make_stylebox(Color(1.0, 0.90, 0.42), Color.WHITE, 24, 4))
	retry_btn.add_theme_stylebox_override("pressed", _make_stylebox(Color(0.90, 0.64, 0.12), Color.WHITE, 24, 4))
	retry_btn.pressed.connect(func(): restart_pressed.emit())
	vb.add_child(retry_btn)


func _add_go_row(grid: GridContainer, label_txt: String, val_txt: String, col: Color) -> Label:
	var k := Label.new()
	k.text = label_txt
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.add_theme_font_size_override("font_size", 20)
	k.add_theme_color_override("font_color", Color(0.80, 0.82, 0.92))
	grid.add_child(k)

	var v := Label.new()
	v.text = val_txt
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_theme_font_size_override("font_size", 28)
	v.add_theme_color_override("font_color", col)
	grid.add_child(v)
	return v


func _process(delta: float) -> void:
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.8)
		_flash_rect.color.a = _flash_alpha

	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			_subtitle_panel.visible = false


func show_flash(col: Color, alpha: float = 0.52) -> void:
	_flash_rect.color = Color(col.r, col.g, col.b, alpha)
	_flash_alpha = alpha


func show_cue(cue_id: String) -> void:
	if not _voice_cues.has(cue_id):
		return
	var cue: Dictionary = _voice_cues[cue_id]
	var col := Color.from_string(str(cue.get("color", "#00f0ff")), Color(0.1, 0.9, 1.0))
	_subtitle_speaker.text = str(cue.get("speaker", "ORACLE")).to_upper()
	_subtitle_speaker.add_theme_color_override("font_color", col)
	_subtitle_text.text = str(cue.get("text", ""))
	_subtitle_panel.visible = true
	_subtitle_timer = float(cue.get("duration", 2.5))


func update_stats(score: int, coins: int, best: int, speed: float) -> void:
	_score_val.text = str(score)
	_coin_val.text = str(coins)
	_best_val.text = str(best)
	_speed_val.text = "SPD %d m/s" % int(round(speed))
	_title_best_lbl.text = "HIGH SCORE: %d" % best


func update_powerups(shield_ratio: float, magnet_ratio: float, surge_charge: float) -> void:
	_shield_bar.visible = shield_ratio > 0.0
	_shield_bar.value = clampf(shield_ratio, 0.0, 1.0)
	_magnet_bar.visible = magnet_ratio > 0.0
	_magnet_bar.value = clampf(magnet_ratio, 0.0, 1.0)
	_surge_bar.value = clampf(surge_charge, 0.0, 1.0)
	var ready := surge_charge >= 1.0
	_surge_btn.text = "SURGE!" if ready else "CHARGE"
	_surge_btn.modulate = Color(1.15, 1.08, 0.85) if ready else Color(0.75, 0.75, 0.82)


func set_mode_title(best: int) -> void:
	_title_best_lbl.text = "HIGH SCORE: %d" % best
	_title_overlay.visible = true
	_gameover_overlay.visible = false
	_touch_dock.visible = false
	_subtitle_panel.visible = false


func set_mode_playing() -> void:
	_title_overlay.visible = false
	_gameover_overlay.visible = false
	_touch_dock.visible = true


func set_mode_gameover(score: int, coins: int, dist_m: int, best: int, is_new_best: bool) -> void:
	_touch_dock.visible = false
	_gameover_overlay.visible = true
	_go_score_val.text = str(score)
	_go_coins_val.text = str(coins)
	_go_dist_val.text = "%d m" % dist_m
	_go_best_val.text = str(best)
	_go_new_record.visible = is_new_best