extends Control
const UI := preload("res://scripts/expedition/expedition_ui.gd")
func _ready() -> void:
	MusicManager.set_context(&"non_combat")
	theme = preload("res://scripts/ui/parchment_theme.gd").make()
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var paper := PanelContainer.new()
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.custom_minimum_size.y = 1100
	var style := StyleBoxTexture.new()
	style.texture = preload("res://assets/ui/route/background.png")
	style.texture_margin_left = 64
	style.texture_margin_right = 64
	style.texture_margin_top = 90
	style.texture_margin_bottom = 90
	style.content_margin_left = 100
	style.content_margin_right = 100
	style.content_margin_top = 100
	style.content_margin_bottom = 100
	paper.add_theme_stylebox_override("panel",style)
	scroll.add_child(paper)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",30)
	paper.add_child(list)
	var title := Label.new()
	title.text = "结局一：王座轮回" if Expedition.won else "英雄末路"
	title.add_theme_font_size_override("font_size",38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)
	var story := Label.new()
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size",23)
	story.text = "魔王倒下了。一股无法抗拒的力量，却驱使你一步步走向他曾端坐的王座。当你坐下，熟悉的阴影重新笼罩大殿。此刻你才明白：你终结的只是魔王的性命，而非他的命运。如今的你，与他又有什么不同？\n\n其它结局暂未开放。" if Expedition.won else "勇者倒在了旅途中，未竟的誓言随风散去。本该宏伟的史诗，在抵达终章之前便戛然而止。"
	list.add_child(story)
	list.add_child(HSeparator.new())
	var rows := [["总计造成伤害",str(roundi(Expedition.journey_damage))+" 点"],["消灭怪物",str(Expedition.journey_kills)+" 只"],["吸收经验",str(Expedition.total_experience)],["获得金币",str(Expedition.journey_gold)+" 枚"],["提升等级",str(Expedition.level-1)+" 次"],["经历节点",str(Expedition.journey_nodes)+" 个"],["获得遗物",str(Expedition.journey_relics)+" 件"]]
	var bold := SystemFont.new()
	bold.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei"])
	bold.font_weight = 700
	for entry in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",20)
		list.add_child(row)
		var label := Label.new()
		label.text = entry[0]+"："
		label.add_theme_font_size_override("font_size",25)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		var value := preload("res://scripts/ui/atlas_number.gd").new()
		value.text = str(entry[1]).get_slice(" ",0)
		row.add_child(value)
		var unit := Label.new()
		unit.text = str(entry[1]).get_slice(" ",1) if str(entry[1]).contains(" ") else ""
		unit.add_theme_font_size_override("font_size",25)
		unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(unit)
	var end := Button.new()
	end.text = "结束旅程"
	end.custom_minimum_size = Vector2(360,65)
	end.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	end.pressed.connect(func(): TideTransition.change_scene("res://scenes/ui/main_menu.tscn"))
	list.add_child(end)
