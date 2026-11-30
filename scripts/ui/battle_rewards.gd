extends CanvasLayer
const UI := preload("res://scripts/expedition/expedition_ui.gd")
const SHEET := preload("res://assets/events/choices.png")
const PAPER := preload("res://assets/ui/parchment/reward_card.png")
var experience_gained := 0
var stage: Control
var cards: HBoxContainer
var next_button: Button
var picker: Node
var card_views: Dictionary = {}
var all_received: Label
var animations := 0
var leave_confirmation: Control
func _ready() -> void:
	layer = 90
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.make_theme()
	var dim := ColorRect.new()
	dim.color = Color(0.06,0.04,0.04,0.92)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	root.add_child(stage)
	stage.size = Vector2(1152,648)
	root.resized.connect(_layout)
	_layout()
	var title := UI.label("战斗胜利",34,UI.GOLD)
	title.position = Vector2(50,28)
	title.size = Vector2(500,45)
	stage.add_child(title)
	var detail := UI.label("拾取经验 %d · 当前等级 %d" % [experience_gained,Expedition.level],18)
	detail.position = Vector2(52,80)
	detail.size = Vector2(700,30)
	stage.add_child(detail)
	cards = HBoxContainer.new()
	cards.position = Vector2(70,135)
	cards.add_theme_constant_override("separation",18)
	stage.add_child(cards)
	picker = null
	for child in get_parent().get_children():
		if child.get_script() == preload("res://scripts/upgrades/upgrade_picker.gd"): picker = child
	if picker != null: picker.completed.connect(_refresh)
	next_button = _button("继续前进", _continue)
	next_button.position = Vector2(820,555)
	next_button.size = Vector2(260,260.0*177/735)
	stage.add_child(next_button)
	all_received = UI.label("已领取所有奖励",32,UI.GOLD)
	all_received.position = Vector2(226,285)
	all_received.size = Vector2(700,70)
	all_received.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(all_received)
	all_received.hide()
	_refresh()
func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var ratio := minf(viewport_size.x/1152, viewport_size.y/648)
	stage.scale = Vector2.ONE*ratio
	stage.position = (viewport_size-Vector2(1152,648)*ratio)/2
func _style(region: Rect2) -> StyleBoxTexture:
	var texture := AtlasTexture.new()
	texture.atlas = SHEET
	texture.region = region
	var style := StyleBoxTexture.new()
	style.texture = texture
	return style
func _button(text: String, callback: Callable, disabled: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.custom_minimum_size = Vector2(210,210.0*177/735)
	button.add_theme_stylebox_override("normal",_style(Rect2(21,113,735,177)))
	button.add_theme_stylebox_override("hover",_style(Rect2(779,113,735,177)))
	button.add_theme_stylebox_override("pressed",_style(Rect2(21,338,735,177)))
	button.add_theme_stylebox_override("disabled",_style(Rect2(779,338,735,177)))
	button.add_theme_stylebox_override("focus",_style(Rect2(779,113,735,177)))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: button.add_theme_color_override(state,Color("#452b17"))
	button.pressed.connect(callback)
	return button
func _card(title: String, icon: Texture2D, text: String, action: String, callback: Callable, disabled: bool) -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(270,360)
	var content := Control.new()
	content.size = Vector2(290,386.6667)
	content.scale = Vector2.ONE*(270.0/290.0)
	cards.add_child(card)
	card.add_child(content)
	var art := TextureRect.new()
	art.texture = PAPER
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := Node2D.new()
	content.add_child(picture)
	var ratio := minf(120.0/icon.get_width(),120.0/icon.get_height())
	var icon_size := icon.get_size()*ratio
	picture.draw.connect(func(): picture.draw_texture_rect(icon,Rect2(Vector2(85,35)+(Vector2(120,120)-icon_size)/2,icon_size),false))
	var heading := UI.label(title,25,Color("#452b17"))
	heading.position = Vector2(20,165)
	heading.size = Vector2(250,36)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	var description := UI.label(text,16,Color("#452b17"))
	description.position = Vector2(25,205)
	description.size = Vector2(240,108)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.max_lines_visible = 5
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	description.tooltip_text = text
	description.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_child(description)
	var button := _button(action,callback,disabled)
	button.position = Vector2(40,322)
	button.size = button.custom_minimum_size
	content.add_child(button)
	return card

func _refresh() -> void:
	var reward: Dictionary = Expedition.battle_rewards
	var visible_keys: Array[String] = []
	if not reward.gold_claimed and reward.gold>0: visible_keys.append("gold")
	var id: String = reward.relic
	if not id.is_empty() and not reward.relic_claimed: visible_keys.append("relic")
	if Expedition.pending_upgrades>0: visible_keys.append("upgrade")
	if not reward.get("recovery_claimed",true) and Expedition.health<Expedition.max_health(): visible_keys.append("recovery")
	for key in card_views.keys():
		if not key in visible_keys:
			var card: Control = card_views[key]
			card_views.erase(key)
			_animate_claim(card)
	for key in visible_keys:
		if card_views.has(key):
			# Rebuild only the still-present card so quantities/availability stay current.
			var previous: Control = card_views[key]
			cards.remove_child(previous)
			previous.queue_free()
		var card: Control
		match key:
			"gold": card = _card("金币",preload("res://assets/ui/stats/gold.png"),"× %d" % reward.gold,"领取金币",_gold,false)
			"relic":
				var description := str(Expedition.ITEMS[id].effect)
				if not Expedition.can_receive_relic(id): description += "\n已持有该唯一遗物"
				card = _card(str(Expedition.ITEMS[id].name),UI.relic_icon(id),description,"领取遗物",_relic,not Expedition.can_receive_relic(id))
			"upgrade": card = _card("升级",preload("res://assets/ui/stats/level.png"),"可选择强化 × %d" % Expedition.pending_upgrades,"选择强化",_upgrade,false)
			"recovery": card = _card("恢复生命",preload("res://assets/ui/stats/health.png"),"恢复%d点生命值" % Expedition.battle_recovery_amount(),"恢复生命",_recovery,false)
		card_views[key] = card
	cards.position.x = (1152.0-visible_keys.size()*270-maxi(0,visible_keys.size()-1)*18)/2
	next_button.disabled = false
	next_button.tooltip_text = ""
	all_received.visible = visible_keys.is_empty() and animations==0

func _animate_claim(card: Control) -> void:
	animations += 1
	card.reparent(stage,true)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node in card.find_children("*","Button",true,false): node.disabled = true
	card.pivot_offset = card.size/2
	var start := card.position
	var tween := create_tween()
	tween.tween_property(card,"position",start+Vector2(0,-26),0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card,"scale",Vector2.ONE*1.06,0.14)
	tween.tween_property(card,"position",start+Vector2(0,48),0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(card,"scale",Vector2.ONE*0.9,0.3)
	tween.parallel().tween_property(card,"modulate:a",0,0.3)
	tween.tween_callback(func():
		card.queue_free()
		animations -= 1
		next_button.disabled = false
		all_received.visible = card_views.is_empty() and animations==0)

func _recovery() -> void:
	if Expedition.claim_battle_recovery():
		get_parent().player.health = Expedition.health
		_refresh()
func _gold() -> void:
	Expedition.claim_battle_gold()
	_refresh()
func _relic() -> void:
	Expedition.claim_battle_relic()
	_refresh()
func _upgrade() -> void:
	if picker != null: picker.begin()
func _continue() -> void:
	if is_instance_valid(leave_confirmation): return
	if not card_views.is_empty():
		_show_leave_confirmation()
	else:
		_leave()

func _show_leave_confirmation() -> void:
	leave_confirmation = Control.new()
	leave_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(leave_confirmation)
	var shade := ColorRect.new()
	shade.color = Color(0,0,0,0.65)
	shade.size = Vector2(1152,648)
	leave_confirmation.add_child(shade)
	var paper := TextureRect.new()
	paper.texture = preload("res://assets/ui/parchment/confirmation_panel.png")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.position = Vector2(276,174)
	paper.size = Vector2(600,300)
	paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	leave_confirmation.add_child(paper)
	var text := UI.label("尚有未领取的奖励，确认离开？",25,Color("#452b17"))
	text.position = Vector2(316,240)
	text.size = Vector2(520,50)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	leave_confirmation.add_child(text)
	var confirm := _button("确认",_leave)
	confirm.position = Vector2(341,347)
	leave_confirmation.add_child(confirm)
	var cancel := _button("取消",_cancel_leave)
	cancel.position = Vector2(601,347)
	leave_confirmation.add_child(cancel)
	cancel.grab_focus()

func _cancel_leave() -> void:
	if is_instance_valid(leave_confirmation):
		leave_confirmation.queue_free()
		leave_confirmation = null
	next_button.grab_focus()

func _leave() -> void:
	Expedition.abandon_battle_rewards()
	get_tree().change_scene_to_file("res://scenes/expedition/route_map.tscn")
