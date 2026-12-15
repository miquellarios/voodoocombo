class_name MatchRanking
extends RefCounted

static func rank(players: Array[Dictionary]) -> Array[Dictionary]:
	var result := players.duplicate(true)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("score", 0)) == int(b.get("score", 0)):
			return int(a.get("max_combo", 0)) > int(b.get("max_combo", 0))
		return int(a.get("score", 0)) > int(b.get("score", 0)))
	return result

## Fase 23: premios divertidos del podio. Devuelve hasta `limit` premios con quién lo gana y cuánto.
## Cada uno: {"key", "name", "value", "player"} (key sirve para el texto: award_<key> y award_value_<key>).
static func fun_awards(players: Array[Dictionary], limit: int = 4) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for rule in [["kills", 1], ["stolen", 2], ["dodges", 2], ["hits_dealt", 3], ["max_combo", 5], ["deaths", 2], ["healed", 1]]:
		var key: String = rule[0]
		var best := -1
		for index in players.size():
			if bool(players[index].get("disconnected", false)): continue
			if best < 0 or int(players[index].get(key, 0)) > int(players[best].get(key, 0)): best = index
		if best < 0 or int(players[best].get(key, 0)) < int(rule[1]): continue
		result.append({"key": key, "name": str(players[best].get("name", "")), "value": int(players[best].get(key, 0)), "player": best})
		if result.size() >= limit: break
	return result

static func awards(players: Array[Dictionary]) -> Dictionary:
	var result := {}
	for pair in [["combo", "Rey del Combo", true], ["stolen", "Manos Largas", true], ["dashes", "Bala Perdida", true], ["sheep", "Oveja Oficial", true], ["hits", "Intocable", false]]:
		var best: Dictionary = {}
		for player in players:
			if best.is_empty() or (int(player.get(pair[0], 0)) > int(best.get(pair[0], 0))) == bool(pair[2]):
				best = player
		result[str(pair[1])] = best.get("name", "")
	return result
