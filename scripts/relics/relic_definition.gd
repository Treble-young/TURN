class_name RelicDefinition
extends Resource
@export var id: String = ""
@export var name: String = ""
@export_multiline var effect: String = ""
@export var icon_path: String = ""
@export_range(0, 99) var icon: int = 0
@export_range(0, 999) var price: int = 24
@export_enum("普通", "稀有") var rarity: int = 0
## 专属遗物不进入战斗、商店、秘藏和随机遗物池。
@export var event_only: bool = false
@export_range(1, 100) var weight: int = 10
@export var max_health: float = 0.0
@export var heal_on_acquire: float = 0.0
@export var full_heal: bool = false
## 百分比用小数；guaranteed_type：0专精光/1专精影。
@export var modifiers: Dictionary = {}
func as_dictionary() -> Dictionary:
 return {"name":name,"effect":effect,"icon_path":icon_path,"icon":icon,"price":price,"rare":rarity==1,"event_only":event_only,"weight":weight,"max_health":max_health,"heal_on_acquire":heal_on_acquire,"full_heal":full_heal,"modifiers":modifiers}
