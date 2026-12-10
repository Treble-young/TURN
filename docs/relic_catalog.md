# 遗物配置

在 Godot 文件系统中打开 `res://assets/relics/catalog.tres`，在 Inspector 展开 `Relics` 后选择对应名称的遗物。

- `Price`：基础售价；行商契约折扣在此基础上计算。各遗物以 catalog 中当前配置为准。
- `Rarity`：普通／稀有。`Weight` 为随机权重，越大越容易出现；当前普通通常为 10，稀有通常为 2。
- `Event Only`：勾选后只由指定事件发放，不进入战斗、商店、秘藏或事件的随机遗物池。
- `Name / Effect / Icon Path / Icon`：名称、描述、独立 PNG 路径、旧图集序号。独立图片优先。
- `Max Health / Heal On Acquire / Full Heal`：获得时的生命上限、即时回血、完全回血配置。
- `Modifiers`：已接入的效果参数，见下表。改动参数后请同步修改描述，并重新运行游戏。

| 参数 | 含义 |
| --- | --- |
| `attack` | 固定增加攻击 |
| `move_speed` | 全形态移速增减，小数百分比 |
| `light_speed / shadow_speed` | 对应形态移速增减 |
| `damage` | 全形态伤害增减 |
| `light_damage / shadow_damage` | 对应形态伤害增减 |
| `enemy_health / enemy_speed` | 非首领生命／移速增减 |
| `incoming_damage` | 玩家受到的伤害增减 |
| `protected_hits` | 每场将伤害降至最多 1 点的次数；无敌期间不消耗 |
| `missing_health_attack` | 当前每缺失 1 生命增加的攻击，回血后实时回落 |
| `victory_gold / victory_experience` | 战斗胜利时额外金币／经验 |
| `rest_gold` | 每次进入休憩之所时获得金币 |
| `light_incoming_damage / shadow_incoming_damage` | 对应形态受到的伤害增减 |
| `damage_cap` | 减伤后单次伤害上限；0 表示不限制 |
| `guaranteed_type` | 祝福保底强化类型：0 专精光，1 专精影 |

新遗物间的同类百分比相加；形态强化、蓄力、连击等原有独立倍率继续参与后续计算。专精选项全部满级时，强化界面继续从其它未满级类型抽取，不提供无效升级；始终保持每种类型至多一个选项。

原有遗物 ID `blade` 保留用于旧存档兼容，现显示为淬火长刃，攻击 +5。其它未列出参数的旧遗物仍使用原有专用机制；修改其说明不会自动改变机制。

修女事件：`res://assets/events/light_shadow_order.tres`。使用 background_13 和已有修女立绘，可在第 1～3 层出现。选项互斥，同局不再出现第二次。

事件去重记录写入节点离开存档。旧存档没有历史事件列表，读取后开始记录；若可用事件耗尽，该节点显示平静的旅途并允许继续，不重复已见事件。

精良软甲由铁匠事件以15金币出售，已恢复至 catalog（事件专属）。两种祝福不再改变开场形态，开场仍由光影值决定：小于等于0为影，大于0为光。
