## Loja simples (seção 16/18): compra com moedas, venda de materiais.
class_name Shop
extends RefCounted


static func buy(shop: Dictionary, item_id: String, inv: Inventory, prog: Progression) -> bool:
	var entry: Array = shop.get("buy", {}).get(item_id, [])
	if entry.is_empty():
		return false
	if not prog.spend_coins(int(entry[1])):
		return false
	inv.add(item_id, int(entry[0]))
	return true


static func sell(shop: Dictionary, item_id: String, inv: Inventory, prog: Progression) -> bool:
	var price := int(shop.get("sell", {}).get(item_id, 0))
	if price <= 0 or inv.count(item_id) <= 0:
		return false
	inv.remove(item_id, 1)
	prog.add_coins(price)
	return true
