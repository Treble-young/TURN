class_name RelicCatalog
extends Resource
@export var relics: Array[RelicDefinition] = []
func as_dictionary() -> Dictionary:
 var result := {}
 for relic in relics:
  if relic != null and not relic.id.is_empty(): result[relic.id] = relic.as_dictionary()
 return result
