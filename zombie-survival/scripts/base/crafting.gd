## Fabricação (seção 17): receitas em data/recipes.json.
class_name Crafting
extends RefCounted


static func can_craft(inv: Inventory, recipe_id: String) -> bool:
	var r: Dictionary = Config.recipes.get(recipe_id, {})
	if r.is_empty():
		return false
	for id in r.inputs:
		if inv.count(id) < int(r.inputs[id]):
			return false
	return true


static func craft(inv: Inventory, recipe_id: String) -> bool:
	if not can_craft(inv, recipe_id):
		return false
	var r: Dictionary = Config.recipes[recipe_id]
	for id in r.inputs:
		inv.remove(id, int(r.inputs[id]))
	for id in r.outputs:
		inv.add(id, int(r.outputs[id]))
	return true
