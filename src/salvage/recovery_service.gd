class_name RecoveryService
extends RefCounted

## Decides what survives a defeat. The heart always survives. Of the remaining wreck,
## a seeded fraction between 40 and 70 percent is recovered, so the same campaign seed
## always recovers the same parts. Only ids from the wreck can be recovered, so recovery
## cannot duplicate ownership.

const FRACTION_MIN: float = 0.4
const FRACTION_MAX: float = 0.7


static func recover(wreck_ids: Array[StringName], heart_id: StringName, campaign_seed: int) -> Array[StringName]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ("recovery|%d" % campaign_seed).hash()

	var others: Array[StringName] = []
	for record_id: StringName in wreck_ids:
		if record_id != heart_id and not others.has(record_id):
			others.append(record_id)
	others.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	for index: int in range(others.size() - 1, 0, -1):
		var swap_with: int = rng.randi_range(0, index)
		var held: StringName = others[index]
		others[index] = others[swap_with]
		others[swap_with] = held

	var fraction: float = rng.randf_range(FRACTION_MIN, FRACTION_MAX)
	var keep_count: int = roundi(others.size() * fraction)

	var recovered: Array[StringName] = []
	if wreck_ids.has(heart_id):
		recovered.append(heart_id)
	for index: int in range(keep_count):
		recovered.append(others[index])
	recovered.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return recovered
