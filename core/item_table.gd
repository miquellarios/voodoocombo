class_name ItemTable
extends RefCounted

const TABLE := {
	"first": {"magnet": 25, "boots": 20, "cloak": 25, "pin": 10, "frost": 5, "sheep": 0, "ring": 0, "bomb": 10, "gold_rain": 5},
	"middle": {"magnet": 15, "boots": 15, "cloak": 12, "pin": 15, "frost": 12, "sheep": 6, "ring": 3, "bomb": 12, "gold_rain": 10},
	"last": {"magnet": 10, "boots": 10, "cloak": 5, "pin": 15, "frost": 12, "sheep": 15, "ring": 8, "bomb": 12, "gold_rain": 13}
}

static func display_key(item: String, mode: String) -> String:
	return "spell_stitch" if item == "ring" and mode == "survival" else "spell_" + item

static func roll(position: String, rng: RandomNumberGenerator) -> String:
	var key := "middle" if position == "middle" else position
	var weights: Dictionary = TABLE.get(key, TABLE["last"]).duplicate()
	var total := 0
	for weight in weights.values():
		total += int(weight)
	var pick := rng.randi_range(1, total)
	for item in weights:
		pick -= int(weights[item])
		if pick <= 0:
			return str(item)
	return "boots"

static func probabilities_sum(position: String) -> int:
	var total := 0
	for item in TABLE.get(position, {}):
		total += int(TABLE[position][item])
	return total
