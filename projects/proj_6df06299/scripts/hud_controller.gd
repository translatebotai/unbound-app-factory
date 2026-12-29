extends CanvasLayer

signal start_requested
signal next_stage_requested
signal retry_requested

var _stage_lbl: Label
var _coins_lbl: Label
var _squad_lbl: Label
var _sfx_btn: Button
var _vib_btn: Button

var _progress_bar: ProgressBar
var _boss_box: PanelContainer
var _boss_name_lbl: Label
var _boss_hp_bar: ProgressBar

var _banner_lbl: Label
var _banner_timer: float = 0.0
var _swipe_hint_lbl: Label
var _swipe_hint_timer: float = 0.0

var _overlay_bg: ColorRect
var _overlay_title: Label
var _overlay_sub: Label
var _primary_btn: Button
var _overlay_mode: String = "start" # start, win, lose

var _upg_squad_btn: Button
var _upg_dmg_btn: Button
var _upg_rate_btn: Button

func _ready() -> void:
	layer = 10
	_build_ui()

	GameState.state_changed.connect(_refresh_hud)
	GameState.boss_updated.connect(_on_boss_updated)
	GameState.banner_message.connect(_on_banner_message)
	GameState.stage_cleared.connect(_on_stage_cleared)
	GameState.game_over_triggered.connect(_on_game_over)

	_refresh_hud()
	show_start_overlay()

func _process(delta: float) -> void:
	if _progress_bar != null:
		_progress_bar.value = lerpf(_progress_bar.value, GameState.stage_progress * 100.0, clampf(delta * 8.0, 0.0, 1.0))

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_lbl.visible = false
		else:
			var alpha: float = clampf(_banner_timer * 2.2, 0.0, 1.0)
			_banner_lbl.modulate.a = alpha

	if _swipe_hint_timer > 0.0:
		_swipe_hint_timer -= delta
		if _swipe_hint_timer <= 0.0:
			_swipe_hint_lbl.visible = false
		else:
			_swipe_hint_lbl.modulate.a = clampf(_swipe_hint_timer, 0.0, 1.0)

func show_start_overlay() -> void:
	_overlay_mode = "start"
	_overlay_bg.visible = true
	_overlay_title.text = "SQUAD RUSH 3D"
	_overlay_title.add_theme_color_override("font_color", Color(0.28, 0.88, 1.0))
	_overlay_sub.text = "Swipe Left / Right to Dodge & Multiply!\nDefeat Bosses to Unlock Next Stages."
	_primary_btn.text = "PLAY STAGE %d" % GameState.stage
	_refresh_upgrade_buttons()

func hide_overlay_for_play(show_hint: bool) -> void:
	_overlay_bg.visible = false
	if show_hint:
		_swipe_hint_lbl.visible = true
		_swipe_hint_lbl.modulate.a = 1.0
		_swipe_hint_timer = 4.5

func _on_stage_cleared(stage_num: int, reward_coins: int) -> void:
	_overlay_mode = "win"
	_overlay_bg.visible = true
	_overlay_title.text = "STAGE %d CLEARED!" % stage_num
	_overlay_title.add_theme_color_override("font_color", Color(0.28, 0.96, 0.50))
	_overlay_sub.text = "Kills: %d   |   Survivors: %d\nReward: +%d COINS" % [
		GameState.kills_in_stage,
		GameState.squad_count,
		reward_coins
	]
	_primary_btn.text = "NEXT STAGE (%d)" % (stage_num + 1)
	_refresh_upgrade_buttons()

func _on_game_over(stage_num: int) -> void:
	_overlay_mode = "lose"
	_overlay_bg.visible = true
	_overlay_title.text = "SQUAD WIPED OUT!"
	_overlay_title.add_theme_color_override("font_color", Color(1.0, 0.30, 0.26))
	_overlay_sub.text = "Stage %d Failed   |   Kills: %d\nUpgrade your squad and try again!" % [
		stage_num,
		GameState.kills_in_stage
	]
	_primary_btn.text = "RETRY STAGE %d" % stage_num
	_refresh_upgrade_buttons()

func _on_boss_updated(active: bool, b_name: String, hp: float, max_hp: float) -> void:
	_boss_box.visible = active
	if active:
		_boss_name_lbl.text = b_name
		_boss_hp_bar.max_value = maxf(1.0, max_hp)
		_boss_hp_bar.value = clampf(hp, 0.0, max_hp)

func _on_banner_message(text: String, color: Color) -> void:
	_banner_lbl.text = text
	_banner_lbl.modulate = Color(color.r, color.g, color.b, 1.0)
	_banner_lbl.visible = true
	_banner_timer = 1.35

func _refresh_hud() -> void:
	if _stage_lbl == null:
		return
	_stage_lbl.text = "STAGE %d" % GameState.stage
	_squad_lbl.text = "SQUAD: %d" % GameState.squad_count
	_coins_lbl.text = "COINS: %d" % GameState.coins
	_refresh_upgrade_buttons()

func _refresh_upgrade_buttons() -> void:
	if _upg_squad_btn == null:
		return
	var c_sq: int = GameState.get_upgrade_cost("squad")
	var c_dm: int = GameState.get_upgrade_cost("damage")
	var c_rt: int = GameState.get_upgrade_cost("rate")

	_upg_squad_btn.text = "START SQUAD +1  (Lv.%d)  -  %d C" % [GameState.upgrade_squad_lvl, c_sq]
	_upg_squad_btn.disabled = GameState.coins < c_sq

	_upg_dmg_btn.text = "BULLET DAMAGE +  (Lv.%d)  -  %d C" % [GameState.upgrade_damage_lvl, c_dm]
	_upg_dmg_btn.disabled = GameState.coins < c_dm

	_upg_rate_btn.text = "FIRE RATE +  (Lv.%d)  -  %d C" % [GameState.upgrade_rate_lvl, c_rt]
	_upg_rate_btn.disabled = GameState.coins < c_rt

func _on_primary_pressed() -> void:
	SoundManager.vibrate(25, true)
	match _overlay_mode:
		"win":
			next_stage_requested.emit()
		"lose":
			retry_requested.emit()
		_:
			start_requested.emit()

func _on_sfx_toggled() -> void:
	SoundManager.sfx_enabled = not SoundManager.sfx_enabled
	_sfx_btn.text = "SFX: ON" if SoundManager.sfx_enabled else "SFX: OFF"

func _on_vib_toggled() -> void:
	SoundManager.vibration_enabled = not SoundManager.vibration_enabled
	_vib_btn.text = "VIB: ON" if SoundManager.vibration_enabled else "VIB: OFF"
	if SoundManager.vibration_enabled:
		SoundManager.vibrate(30, true)

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP BAR ---
	var top_panel := PanelContainer.new()
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.anchor_top = 0.0
	top_panel.offset_left = 14
	top_panel.offset_right = -14
	top_panel.offset_top = 18
	top_panel.offset_bottom = 96
	top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.09, 0.14, 0.84), Color(0.22, 0.62, 0.92, 0.7), 14))
	root.add_child(top_panel)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	top_panel.add_child(top_hb)

	_stage_lbl = _make_label("STAGE 1", 24, Color(1.0, 0.86, 0.24))
	_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(_stage_lbl)

	_squad_lbl = _make_label("SQUAD: 3", 22, Color(0.28, 0.90, 1.0))
	_squad_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_squad_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_hb.add_child(_squad_lbl)

	_coins_lbl = _make_label("COINS: 0", 22, Color(0.98, 0.80, 0.22))
	_coins_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_hb.add_child(_coins_lbl)

	# --- STAGE PROGRESS BAR + AUDIO TOGGLES ---
	var sub_row := HBoxContainer.new()
	sub_row.anchor_left = 0.0
	sub_row.anchor_right = 1.0
	sub_row.offset_left = 18
	sub_row.offset_right = -18
	sub_row.offset_top = 104
	sub_row.offset_bottom = 148
	sub_row.add_theme_constant_override("separation", 10)
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sub_row)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar.custom_minimum_size = Vector2(0, 20)
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_progress_bar.add_theme_stylebox_override("background", _bar_style(Color(0.08, 0.11, 0.16, 0.85), 8))
	_progress_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.18, 0.78, 1.0), 8))
	sub_row.add_child(_progress_bar)

	_sfx_btn = _make_small_toggle("SFX: ON", _on_sfx_toggled)
	sub_row.add_child(_sfx_btn)

	_vib_btn = _make_small_toggle("VIB: ON", _on_vib_toggled)
	sub_row.add_child(_vib_btn)

	# --- BOSS HP BAR ---
	_boss_box = PanelContainer.new()
	_boss_box.anchor_left = 0.08
	_boss_box.anchor_right = 0.92
	_boss_box.offset_top = 158
	_boss_box.offset_bottom = 232
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_theme_stylebox_override("panel", _panel_style(Color(0.16, 0.04, 0.06, 0.90), Color(1.0, 0.28, 0.22, 0.95), 12))
	root.add_child(_boss_box)

	var boss_vb := VBoxContainer.new()
	boss_vb.add_theme_constant_override("separation", 6)
	boss_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(boss_vb)

	_boss_name_lbl = _make_label("BOSS", 22, Color(1.0, 0.86, 0.34))
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_vb.add_child(_boss_name_lbl)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.show_percentage = false
	_boss_hp_bar.custom_minimum_size = Vector2(0, 22)
	_boss_hp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.12, 0.04, 0.04), 6))
	_boss_hp_bar.add_theme_stylebox_override("fill", _bar_style(Color(1.0, 0.22, 0.16), 6))
	boss_vb.add_child(_boss_hp_bar)

	# --- CENTER POP-UP BANNER ---
	_banner_lbl = _make_label("", 36, Color.WHITE)
	_banner_lbl.anchor_left = 0.05
	_banner_lbl.anchor_right = 0.95
	_banner_lbl.anchor_top = 0.24
	_banner_lbl.anchor_bottom = 0.32
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_constant_override("outline_size", 8)
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08))
	_banner_lbl.visible = false
	_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner_lbl)

	# --- SWIPE HINT ---
	_swipe_hint_lbl = _make_label("<<<  SWIPE LEFT / RIGHT TO MOVE  >>>", 22, Color(0.95, 0.98, 1.0))
	_swipe_hint_lbl.anchor_left = 0.05
	_swipe_hint_lbl.anchor_right = 0.95
	_swipe_hint_lbl.anchor_top = 0.86
	_swipe_hint_lbl.anchor_bottom = 0.92
	_swipe_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_swipe_hint_lbl.add_theme_constant_override("outline_size", 6)
	_swipe_hint_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08))
	_swipe_hint_lbl.visible = false
	_swipe_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_swipe_hint_lbl)

	# --- START / WIN / LOSE + UPGRADE SHOP OVERLAY ---
	_overlay_bg = ColorRect.new()
	_overlay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_bg.color = Color(0.03, 0.05, 0.09, 0.72)
	root.add_child(_overlay_bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_bg.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.11, 0.17, 0.96), Color(0.24, 0.68, 1.0, 0.85), 20))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	_overlay_title = _make_label("SQUAD RUSH 3D", 40, Color(0.28, 0.88, 1.0))
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_overlay_title)

	_overlay_sub = _make_label("", 22, Color(0.86, 0.90, 0.96))
	_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_overlay_sub)

	var shop_hdr := _make_label("--- SQUAD UPGRADES ---", 20, Color(1.0, 0.82, 0.28))
	shop_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(shop_hdr)

	_upg_squad_btn = _make_shop_button(func(): GameState.buy_upgrade("squad"))
	vb.add_child(_upg_squad_btn)

	_upg_dmg_btn = _make_shop_button(func(): GameState.buy_upgrade("damage"))
	vb.add_child(_upg_dmg_btn)

	_upg_rate_btn = _make_shop_button(func(): GameState.buy_upgrade("rate"))
	vb.add_child(_upg_rate_btn)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vb.add_child(spacer)

	_primary_btn = Button.new()
	_primary_btn.text = "PLAY STAGE 1"
	_primary_btn.custom_minimum_size = Vector2(0, 74)
	_primary_btn.add_theme_font_size_override("font_size", 28)
	_primary_btn.add_theme_stylebox_override("normal", _btn_style(Color(0.14, 0.72, 0.36), Color(0.32, 0.98, 0.56)))
	_primary_btn.add_theme_stylebox_override("hover", _btn_style(Color(0.18, 0.82, 0.42), Color(0.42, 1.0, 0.62)))
	_primary_btn.add_theme_stylebox_override("pressed", _btn_style(Color(0.10, 0.56, 0.28), Color(0.24, 0.86, 0.46)))
	_primary_btn.pressed.connect(_on_primary_pressed)
	vb.add_child(_primary_btn)

func _make_label(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _make_small_toggle(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(96, 36)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", _btn_style(Color(0.12, 0.17, 0.25), Color(0.30, 0.52, 0.76)))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(0.08, 0.12, 0.18), Color(0.22, 0.42, 0.62)))
	b.pressed.connect(cb)
	return b

func _make_shop_button(cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", _btn_style(Color(0.14, 0.28, 0.46), Color(0.30, 0.66, 0.98)))
	b.add_theme_stylebox_override("hover", _btn_style(Color(0.18, 0.36, 0.58), Color(0.42, 0.78, 1.0)))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(0.10, 0.22, 0.36), Color(0.24, 0.56, 0.86)))
	b.add_theme_stylebox_override("disabled", _btn_style(Color(0.14, 0.16, 0.20), Color(0.25, 0.28, 0.34)))
	b.pressed.connect(cb)
	return b

func _panel_style(bg: Color, border: Color, rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

func _bar_style(bg: Color, rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(rad)
	return sb

func _btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	return sb
